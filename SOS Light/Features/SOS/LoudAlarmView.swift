//
//  LoudAlarmView.swift
//  SOS Light
//
//  Loud Alarm: one tap for a siren at full strength, to draw attention and
//  to startle someone who is bothering you. It is a personal alarm, not a
//  distress signal: SOS (light, screen and whistle tone) is for being found.
//
//  The siren is a recorded sweep (AlarmSiren.wav, 2.3 to 3.8 kHz four times
//  a second) played on a loop. Like the SOS tone it uses the .playback audio
//  session, so it sounds with the Ring/Silent switch set to silent. The app
//  has no background audio mode, so the alarm stops when the phone is locked
//  or the app is left; the screen says so.
//
//  The alarm screen and the fake call open in their own window (see
//  OverlayWindow) so they appear whatever else the app is showing.
//

import AVFoundation
import SwiftUI
import UIKit

// MARK: - Debug mute

/// In the simulator every sound plays through the Mac's speakers. Launching
/// a debug build with `-Debug.muteAudio YES` keeps the app silent. Release
/// builds always play at full strength.
enum DebugAudio {
    static var isMuted: Bool {
        #if DEBUG
        return UserDefaults.standard.bool(forKey: "Debug.muteAudio")
        #else
        return false
        #endif
    }

    static var volume: Float { isMuted ? 0 : 1 }
}

/// Debug builds only: says on screen that the mute switch was read, since
/// a screenshot can't show silence. Nothing in a release build.
struct DebugMuteNote: View {
    var body: some View {
        #if DEBUG
        if DebugAudio.isMuted {
            Text("Debug: audio muted")
                .font(.caption2.bold())
                .foregroundColor(.black)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color.yellow)
                .clipShape(Capsule())
        }
        #endif
    }
}

// MARK: - Looping sound

/// A bundled sound played on a loop.
final class LoopingSound {
    private let resource: String
    private let fileExtension: String
    private var player: AVAudioPlayer?

    init(resource: String, withExtension fileExtension: String) {
        self.resource = resource
        self.fileExtension = fileExtension
    }

    /// Starts the sound. Safe to call again and again: it does nothing while
    /// the sound is playing and restarts it after an interruption such as a
    /// phone call.
    func play() {
        if player == nil, let url = Bundle.main.url(forResource: resource, withExtension: fileExtension) {
            let newPlayer = try? AVAudioPlayer(contentsOf: url)
            newPlayer?.numberOfLoops = -1
            newPlayer?.volume = DebugAudio.volume
            newPlayer?.prepareToPlay()
            player = newPlayer
        }
        guard let player, !player.isPlaying else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [])
            try session.setActive(true)
        } catch {
            // No audio available (for example during a phone call).
        }
        player.play()
    }

    func stop() {
        guard let player else { return }
        let wasPlaying = player.isPlaying
        player.stop()
        player.currentTime = 0
        if wasPlaying {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
    }
}

// MARK: - Screen awake

/// Keeps the screen on while the alarm sounds or a fake call runs, and puts
/// the setting back afterwards.
final class ScreenAwakeHold {
    private var before: Bool?

    func begin() {
        if before == nil { before = UIApplication.shared.isIdleTimerDisabled }
        UIApplication.shared.isIdleTimerDisabled = true
    }

    func end() {
        guard let before else { return }
        UIApplication.shared.isIdleTimerDisabled = before
        self.before = nil
    }

    /// SOS keeps the screen on too, and stops when the app goes to the
    /// background. A value saved before that would switch the screen lock
    /// off for good, so it is dropped.
    func appWentToBackground() {
        if before != nil { before = false }
    }
}

// MARK: - Overlay window

/// A screen in its own window, above everything else in the app.
///
/// The alarm can be asked for from a Siri shortcut or the Action button, and
/// a fake call from a notification, while a sheet is open. SwiftUI can't
/// present a second sheet or cover then; a window always shows.
final class OverlayWindow {
    private var window: UIWindow?

    var isShowing: Bool { window != nil }

    /// False when there is no scene to show in yet (the app is still
    /// launching). The caller tries again once the app is active.
    @discardableResult
    func show<Content: View>(_ content: Content) -> Bool {
        if window != nil { return true }
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first else {
            return false
        }
        // Put the keyboard away: it would sit on top of the buttons.
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)

        let host = UIHostingController(rootView: content)
        host.view.backgroundColor = .black
        // VoiceOver stays on this screen instead of reading what's under it.
        host.view.accessibilityViewIsModal = true

        let overlay = UIWindow(windowScene: scene)
        overlay.windowLevel = .alert
        overlay.overrideUserInterfaceStyle = .dark
        overlay.rootViewController = host
        overlay.makeKeyAndVisible()
        window = overlay
        UIAccessibility.post(notification: .screenChanged, argument: host.view)
        return true
    }

    func hide() {
        guard let overlay = window else { return }
        window = nil
        let scene = overlay.windowScene
        // A sheet opened from this screen (Call for Help) goes with it.
        overlay.rootViewController?.dismiss(animated: false)
        overlay.isHidden = true
        overlay.rootViewController = nil
        // Hand the keyboard and VoiceOver back to the app's own window.
        scene?.windows.first { $0.windowLevel == .normal && !$0.isHidden }?.makeKey()
        UIAccessibility.post(notification: .screenChanged, argument: nil)
    }
}

// MARK: - Alarm

/// The one alarm in the app. Used on the main thread only.
final class LoudAlarm: ObservableObject {
    static let shared = LoudAlarm()

    static let title = String(localized: "Loud Alarm")
    static let icon = "megaphone.fill"
    /// Below this the screen asks for more volume.
    static let quietVolume: Float = 0.6

    @Published private(set) var isSounding = false
    @Published private(set) var volume: Float = 1
    /// Where the sound is going when it isn't the phone's own speaker
    /// (headphones, a car, a Bluetooth speaker). Nil when it is.
    @Published private(set) var otherOutput: String?

    private let siren = LoopingSound(resource: "AlarmSiren", withExtension: "wav")
    private let overlay = OverlayWindow()
    private let awake = ScreenAwakeHold()
    private var timer: Timer?

    private init() {
        // No background audio: stop cleanly so the screen matches what the
        // user hears when they come back.
        NotificationCenter.default.addObserver(
            forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main
        ) { [weak self] _ in
            guard let self else { return }
            self.awake.appWentToBackground()
            self.stopSound()
        }
    }

    /// Opens the alarm screen and starts the siren at once.
    func start() {
        overlay.show(LoudAlarmView(alarm: self))
        startSound()
    }

    func startSound() {
        guard !isSounding else { return }
        isSounding = true
        awake.begin()
        // This may be a real emergency: no rating or tip prompts afterwards.
        EmergencyContext.markSOSUsed()
        siren.play()
        readOutput()
        // Twice a second: restart the siren if a call or another app cut it
        // off, and keep the volume and headphone warnings up to date.
        let newTimer = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
            guard let self, self.isSounding else { return }
            self.siren.play()
            self.readOutput()
        }
        RunLoop.main.add(newTimer, forMode: .common)
        timer = newTimer
    }

    func stopSound() {
        guard isSounding else { return }
        isSounding = false
        timer?.invalidate()
        timer = nil
        siren.stop()
        awake.end()
    }

    /// Stops the siren and closes the alarm screen.
    func close() {
        stopSound()
        overlay.hide()
    }

    private func readOutput() {
        let session = AVAudioSession.sharedInstance()
        let newVolume = session.outputVolume
        if newVolume != volume { volume = newVolume }

        let other = session.currentRoute.outputs.first { $0.portType != .builtInSpeaker }
        var name: String?
        if let other {
            switch other.portType {
            case .headphones: name = String(localized: "headphones")
            case .carAudio: name = String(localized: "the car")
            default: name = other.portName.isEmpty ? String(localized: "another speaker") : other.portName
            }
        }
        if name != otherOutput { otherOutput = name }
    }
}

// MARK: - Screen

/// Black and white in every look, like the SOS screen while it broadcasts:
/// nothing to read wrong in a hurry.
struct LoudAlarmView: View {
    @ObservedObject var alarm: LoudAlarm
    @CurrentTheme private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse = false
    @State private var showCall = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 14) {
                DebugMuteNote()

                Spacer(minLength: 0)

                Image(systemName: alarm.isSounding ? "speaker.wave.3.fill" : "speaker.slash.fill")
                    .font(.system(size: 60, weight: .bold))
                    .foregroundColor(.white)
                    .opacity(alarm.isSounding && pulse ? 0.35 : 1)
                    .frame(height: 76)
                    .accessibilityHidden(true)

                Text(theme.label(alarm.isSounding ? String(localized: "Alarm on") : String(localized: "Alarm off")))
                    .font(theme.titleFont(34))
                    .tracking(theme.isModern ? 0 : 2)
                    .foregroundColor(.white)
                    .accessibilityAddTraits(.isHeader)

                Text(alarm.isSounding
                     ? String(localized: "Hold the phone up with the speaker uncovered. The alarm stops if you lock the phone or leave SOS Light.")
                     : String(localized: "The siren has stopped."))
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .foregroundColor(.white.opacity(0.75))
                    .fixedSize(horizontal: false, vertical: true)

                if alarm.isSounding {
                    warnings
                }

                Spacer(minLength: 0)

                if alarm.isSounding {
                    Button(action: { alarm.stopSound() }) {
                        Label(theme.label(String(localized: "Stop alarm")), systemImage: "stop.fill")
                            .font(theme.buttonFont(26))
                            .frame(maxWidth: .infinity)
                            .frame(height: 108)
                            .background(Color.white)
                            .foregroundColor(.black)
                            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    }
                    outlined(String(localized: "Stop & Call for Help"), icon: "phone.fill") {
                        alarm.stopSound()
                        showCall = true
                    }
                } else {
                    Button(action: { alarm.startSound() }) {
                        Label(theme.label(String(localized: "Sound alarm again")), systemImage: "speaker.wave.3.fill")
                            .font(theme.buttonFont(20))
                            .frame(maxWidth: .infinity)
                            .frame(height: 76)
                            .background(Color.white)
                            .foregroundColor(.black)
                            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    }
                    outlined(String(localized: "Call for Help"), icon: "phone.fill") { showCall = true }
                    Button(action: { alarm.close() }) {
                        Text("Close")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                }
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 18)
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 0.45).repeatForever(autoreverses: true)) { pulse = true }
        }
        .sheet(isPresented: $showCall) { EmergencyCallView(isPresented: $showCall) }
    }

    // What would make the siren quieter than it can be.
    @ViewBuilder
    private var warnings: some View {
        if let output = alarm.otherOutput {
            warning("headphones",
                    String(localized: "The sound is going to \(output), not the phone's speaker. Disconnect it so people nearby can hear."))
        }
        if alarm.volume < LoudAlarm.quietVolume {
            warning("speaker.wave.1.fill", String(localized: "Volume is low. Press the volume-up button until it is at the top."))
        }
    }

    private func warning(_ icon: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .bold))
                .frame(width: 24)
                .accessibilityHidden(true)
            Text(text)
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .foregroundColor(.black)
        .padding(12)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func outlined(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(theme.buttonFont(17))
                .frame(maxWidth: .infinity, minHeight: 54)
                .foregroundColor(.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Color.white, lineWidth: 1.5)
                )
        }
    }
}
