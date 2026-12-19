//
//  FakeCallView.swift
//  SOS Light
//
//  Fake Call: the phone rings and shows a caller after a short wait, to
//  give a reason to step away or to look like someone is expecting you.
//  Nobody is called and nothing leaves the phone.
//
//  With SOS Light open, the call screen rings by itself. With the phone
//  locked or another app open, the ring arrives as a notification (if the
//  user allows them); tapping it opens the call screen.
//
//  The screens are SOS Light's own design, on purpose: they don't copy the
//  iPhone's call screen.
//

import AudioToolbox
import SwiftUI
import UIKit
import UserNotifications

// MARK: - Store

/// The one fake call in the app. Used on the main thread only.
final class FakeCallStore: ObservableObject {
    static let shared = FakeCallStore()

    static let title = String(localized: "Fake Call")
    static let icon = "phone.arrow.down.left"
    static let categoryID = "FAKE_CALL"
    static let answerActionID = "FAKE_CALL_ANSWER"
    static let declineActionID = "FAKE_CALL_DECLINE"
    static let defaultCaller = String(localized: "Home")
    /// Seconds before the phone rings.
    static let delays = [10, 30, 60, 300]
    /// An unanswered call gives up after this long.
    static let ringSeconds: TimeInterval = 40

    private static let nameKey = "FakeCall.callerName"
    private static let delayKey = "FakeCall.delay"
    private static let ringAtKey = "FakeCall.ringAt"
    private static let notificationID = "fake-call"

    enum Phase { case idle, waiting, ringing, inCall }

    @Published var callerName: String {
        didSet { UserDefaults.standard.set(callerName, forKey: Self.nameKey) }
    }
    @Published var delay: Int {
        didSet { UserDefaults.standard.set(delay, forKey: Self.delayKey) }
    }
    @Published private(set) var phase: Phase = .idle
    @Published private(set) var now = Date()
    @Published private(set) var ringAt: Date?
    @Published private(set) var answeredAt: Date?
    /// For the rating moment: a possible emergency already happened before this call
    /// (SOS, Send My Location, alarm, low battery), or Call for Help was used during it.
    private var emergencyAroundCall = false
    /// False once the user has said no to notifications: the call can then
    /// only arrive while SOS Light is open.
    @Published private(set) var notificationsAllowed: Bool?

    private let ring = LoopingSound(resource: "FakeCallRing", withExtension: "caf")
    private let overlay = OverlayWindow()
    private let awake = ScreenAwakeHold()
    private let center = UNUserNotificationCenter.current()
    private var timer: Timer?
    private var ringingSince: Date?
    private var lastBuzz = Date.distantPast

    private init() {
        let defaults = UserDefaults.standard
        callerName = defaults.string(forKey: Self.nameKey) ?? Self.defaultCaller
        let saved = defaults.integer(forKey: Self.delayKey)
        // 30 seconds unless changed: 10 is too soon to look natural.
        delay = Self.delays.contains(saved) ? saved : 30
        NotificationCenter.default.addObserver(
            forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main
        ) { [weak self] _ in
            self?.awake.appWentToBackground()
        }
    }

    /// The name on the call screen: what the user typed, or "Home".
    var displayName: String {
        let name = callerName.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? Self.defaultCaller : name
    }

    static func delayLabel(_ seconds: Int) -> String {
        seconds < 60 ? String(localized: "\(seconds) sec") : String(localized: "\(seconds / 60) min")
    }

    // MARK: Steps of a call

    /// Starts the countdown and opens the call screen.
    func schedule() {
        guard phase == .idle else {
            showScreen()
            return
        }
        let time = Date().addingTimeInterval(TimeInterval(delay))
        ringAt = time
        UserDefaults.standard.set(time, forKey: Self.ringAtKey)
        now = Date()
        phase = .waiting
        // Treated as a possible emergency for 6 hours (Relax tab, tip lines). The one
        // exception is a calm call's rating moment (see end()).
        emergencyAroundCall = EmergencyContext.isLikelyEmergency
        EmergencyContext.markSOSUsed()
        scheduleNotification(at: time)
        startClock()
        showScreen()
    }

    /// The phone rings: the countdown ran out, or the notification was tapped.
    func ringNow() {
        guard phase == .idle || phase == .waiting else {
            showScreen()
            return
        }
        center.removePendingNotificationRequests(withIdentifiers: [Self.notificationID])
        center.removeDeliveredNotifications(withIdentifiers: [Self.notificationID])
        now = Date()
        ringingSince = now
        phase = .ringing
        awake.begin()
        ring.play()
        buzz()
        startClock()
        showScreen()
    }

    func answer() {
        guard phase != .inCall else { return }
        ring.stop()
        clearNotification()
        now = Date()
        answeredAt = now
        ringingSince = nil
        phase = .inCall
        awake.begin()
        // Like a real call: the screen goes dark against the ear, so a
        // cheek can't press End Call.
        UIDevice.current.isProximityMonitoringEnabled = true
        startClock()
        showScreen()
    }

    /// Call for Help was tapped during the call: no rating moment afterwards.
    func calledForHelp() { emergencyAroundCall = true }

    /// Cancel, decline, hang up or no answer: everything back to nothing.
    func end() {
        // A calm call: answered, talked through for 30 seconds or more, then End Call,
        // with no real emergency before or during it. Decline and Cancel never count.
        let calm = phase == .inCall && !emergencyAroundCall
            && Date().timeIntervalSince(answeredAt ?? Date()) >= 30
        emergencyAroundCall = false
        ring.stop()
        timer?.invalidate()
        timer = nil
        clearNotification()
        UserDefaults.standard.removeObject(forKey: Self.ringAtKey)
        UIDevice.current.isProximityMonitoringEnabled = false
        awake.end()
        ringAt = nil
        answeredAt = nil
        ringingSince = nil
        phase = .idle
        overlay.hide()
        if calm { GoodMoments.celebrate(afterCalmFakeCall: true) }
    }

    /// When the app opens or comes back: pick up a call that was set before
    /// the app was closed, and put the call screen back if it is missing.
    func resume() {
        if phase == .idle, let saved = UserDefaults.standard.object(forKey: Self.ringAtKey) as? Date {
            if Date() < saved.addingTimeInterval(Self.ringSeconds) {
                ringAt = saved
                phase = .waiting
                startClock()
                tick()
            } else {
                UserDefaults.standard.removeObject(forKey: Self.ringAtKey)
            }
        }
        if phase != .idle { showScreen() }
    }

    // MARK: Clock

    private func startClock() {
        guard timer == nil else { return }
        let newTimer = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(newTimer, forMode: .common)
        timer = newTimer
    }

    private func tick() {
        now = Date()
        switch phase {
        case .waiting:
            guard let ringAt else {
                end()
                return
            }
            if now >= ringAt.addingTimeInterval(Self.ringSeconds) {
                end() // came back too late: the call was missed
            } else if now >= ringAt {
                ringNow()
            }
        case .ringing:
            if let ringingSince, now >= ringingSince.addingTimeInterval(Self.ringSeconds) {
                end() // nobody answered
            } else {
                ring.play() // restarts after an interruption
                buzz()
            }
        case .inCall, .idle:
            break
        }
    }

    // One buzz with each ring.
    private func buzz() {
        guard now.timeIntervalSince(lastBuzz) >= 1.5 else { return }
        lastBuzz = now
        AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
    }

    private func showScreen() {
        overlay.show(FakeCallView(store: self))
    }

    // MARK: Notification

    static func category() -> UNNotificationCategory {
        let answer = UNNotificationAction(identifier: answerActionID, title: String(localized: "Answer"), options: [.foreground])
        let decline = UNNotificationAction(identifier: declineActionID, title: String(localized: "Decline"), options: [])
        return UNNotificationCategory(identifier: categoryID, actions: [answer, decline], intentIdentifiers: [], options: [])
    }

    private func scheduleNotification(at time: Date) {
        // Asked for only now, when the user wants the call.
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            DispatchQueue.main.async {
                self.notificationsAllowed = granted
                guard self.phase == .waiting, self.ringAt == time else { return }
                guard granted else {
                    // The call can only ring on this screen: keep it on.
                    self.awake.begin()
                    return
                }
                let wait = time.timeIntervalSinceNow
                guard wait > 0.5 else { return }
                let content = UNMutableNotificationContent()
                content.title = self.displayName
                content.body = String(localized: "Incoming call")
                content.categoryIdentifier = Self.categoryID
                if !DebugAudio.isMuted {
                    content.sound = UNNotificationSound(named: UNNotificationSoundName("FakeCallRing.caf"))
                }
                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: wait, repeats: false)
                self.center.add(UNNotificationRequest(identifier: Self.notificationID, content: content, trigger: trigger))
            }
        }
    }

    private func clearNotification() {
        center.removePendingNotificationRequests(withIdentifiers: [Self.notificationID])
        center.removeDeliveredNotifications(withIdentifiers: [Self.notificationID])
    }
}

// MARK: - Screen

struct FakeCallView: View {
    @ObservedObject var store: FakeCallStore
    @CurrentTheme private var theme
    @State private var showCall = false

    var body: some View {
        ZStack {
            theme.backgroundView

            VStack(spacing: 0) {
                DebugMuteNote()
                switch store.phase {
                case .waiting, .idle:
                    waiting
                case .ringing:
                    ringing
                case .inCall:
                    inCall
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 20)
        }
        .sheet(isPresented: $showCall) { EmergencyCallView(isPresented: $showCall) }
    }

    // MARK: Waiting

    private var waiting: some View {
        VStack(spacing: 14) {
            Spacer(minLength: 0)

            Image(systemName: FakeCallStore.icon)
                .font(.system(size: 44, weight: .semibold))
                .foregroundColor(theme.accent)
                .accessibilityHidden(true)

            Text("\(store.displayName) calls in")
                .font(.title3.weight(.semibold))
                .foregroundColor(theme.textSecondary)
                .multilineTextAlignment(.center)

            Text(Self.clock(secondsLeft.rounded(.up)))
                .font(.system(size: 64, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundColor(theme.textPrimary)
                .accessibilityLabel("\(Int(secondsLeft.rounded(.up))) seconds")

            Text(store.notificationsAllowed == false
                 ? String(localized: "Notifications are off for SOS Light, so the call can only ring while this screen is open. Keep the phone unlocked.")
                 : String(localized: "Lock your phone or keep it in your hand. When it rings, answer and talk as if someone is there."))
                .font(.subheadline)
                .foregroundColor(theme.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            // With the phone locked the call arrives as a notification, and
            // that follows the Ring/Silent switch: a muted phone stays silent.
            Label(String(localized: "Don't mute your phone, and turn the volume up. On silent, a locked phone won't ring."),
                  systemImage: "speaker.wave.2.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundColor(theme.textPrimary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)

            Button(action: { store.ringNow() }) {
                Label("Ring Now", systemImage: "bell.fill")
            }
            .buttonStyle(ThemedPrimaryButtonStyle(theme: theme))

            Button(action: { store.end() }) {
                Text("Cancel")
            }
            .buttonStyle(ThemedSecondaryButtonStyle(theme: theme))
        }
    }

    private var secondsLeft: TimeInterval {
        max(0, (store.ringAt ?? store.now).timeIntervalSince(store.now))
    }

    // MARK: Ringing

    private var ringing: some View {
        VStack(spacing: 14) {
            Spacer(minLength: 0)

            caller(status: String(localized: "Incoming call"))

            Spacer(minLength: 0)

            HStack(spacing: 12) {
                Button(action: { store.end() }) {
                    Label("Decline", systemImage: "phone.down.fill")
                }
                .buttonStyle(ThemedSecondaryButtonStyle(theme: theme))

                Button(action: { store.answer() }) {
                    Label("Answer", systemImage: "phone.fill")
                }
                .buttonStyle(ThemedPrimaryButtonStyle(theme: theme))
            }
        }
    }

    // MARK: In the call

    private var inCall: some View {
        VStack(spacing: 14) {
            Spacer(minLength: 0)

            caller(status: Self.clock(store.now.timeIntervalSince(store.answeredAt ?? store.now)))

            Text("Nobody is on the line. Talk as if they are: say where you are and that someone is waiting for you.")
                .font(.footnote)
                .foregroundColor(theme.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 6)

            Spacer(minLength: 0)

            Button(action: { store.end() }) {
                Label("End Call", systemImage: "phone.down.fill")
            }
            .buttonStyle(ThemedPrimaryButtonStyle(theme: theme))

            // The way out of pretending: the real numbers.
            Button(action: { store.calledForHelp(); showCall = true }) {
                Label("Call for Help", systemImage: "phone.fill")
            }
            .buttonStyle(ThemedSecondaryButtonStyle(theme: theme))
        }
    }

    // MARK: Pieces

    /// A raised round cap behind the caller's initial (outlined in Classic).
    private var avatarCap: some View {
        let palette = TactilePalette.idle(theme)
        return ZStack {
            if palette.flat {
                Circle().fill(theme.elevated)
                Circle().strokeBorder(theme.border, lineWidth: 1)
            } else {
                Circle().fill(palette.capSide).offset(y: 5)
                    .shadow(color: Color.black.opacity(0.4), radius: 6, x: 0, y: 6)
                Circle().fill(palette.cap)
                    .overlay(Circle().strokeBorder(
                        LinearGradient(colors: [Color.white.opacity(0.28), .clear, Color.black.opacity(0.2)],
                                       startPoint: .top, endPoint: .bottom),
                        lineWidth: 1.5))
            }
        }
    }

    private func caller(status: String) -> some View {
        VStack(spacing: 12) {
            Text(String(store.displayName.prefix(1)).uppercased())
                .font(.system(size: 44, weight: .bold, design: .rounded))
                .foregroundColor(theme.textPrimary)
                .frame(width: 104, height: 104)
                .background(avatarCap)
                .accessibilityHidden(true)

            Text(store.displayName)
                .font(.system(size: 36, weight: .bold))
                .foregroundColor(theme.textPrimary)
                .lineLimit(2)
                .minimumScaleFactor(0.6)
                .multilineTextAlignment(.center)

            Text(status)
                .font(.title3.monospacedDigit())
                .foregroundColor(theme.textSecondary)
        }
    }

    // 0:07, 12:05
    private static func clock(_ interval: TimeInterval) -> String {
        let seconds = max(0, Int(interval))
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}
