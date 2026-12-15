//
//  SignalReminderService.swift
//  SOS Light
//
//  Signal reminders: while waiting to be found, the best battery plan is to
//  lock the phone and signal in short rounds. A local notification every
//  10 minutes says "time to signal"; tapping it opens the app and runs one
//  1-minute SOS round, then the user goes quiet and listens.
//
//  Reminders are a fixed series (3 hours), not an endless repeat, so a
//  forgotten setting never nags for days. Using SOS restarts the series, so
//  the next reminder is always 10 minutes after the last signal.
//  Everything is local: no network, no server.
//

import Foundation
import UserNotifications

final class SignalReminderService: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    static let shared = SignalReminderService()

    static let intervalMinutes = 10
    static let reminderCount = 18 // 18 × 10 min = 3 hours
    static let categoryID = "SIGNAL_REMINDER"
    static let signalActionID = "SIGNAL_NOW"

    private static let enabledKey = "SignalReminders.enabled"
    private static let endsAtKey = "SignalReminders.endsAt"
    private static let idPrefix = "signal-reminder-"

    @Published private(set) var isOn: Bool
    @Published private(set) var endsAt: Date?
    @Published var showPermissionAlert = false

    private let center = UNUserNotificationCenter.current()

    private override init() {
        let defaults = UserDefaults.standard
        let end = defaults.object(forKey: Self.endsAtKey) as? Date
        let stillRunning = defaults.bool(forKey: Self.enabledKey) && (end ?? .distantPast) > Date()
        isOn = stillRunning
        endsAt = stillRunning ? end : nil
        super.init()
    }

    // Call at launch: the delegate must be set before the app finishes
    // launching so a tap on a reminder that cold-launches the app is handled.
    func activate() {
        center.delegate = self
        let signal = UNNotificationAction(
            identifier: Self.signalActionID,
            title: String(localized: "Signal Now"),
            options: [.foreground]
        )
        let category = UNNotificationCategory(
            identifier: Self.categoryID,
            actions: [signal],
            intentIdentifiers: [],
            options: []
        )
        TripPlanStore.registerCategory(on: center, adding: [category, FakeCallStore.category()])
    }

    // MARK: On / off

    func setOn(_ on: Bool) {
        on ? turnOn() : turnOff()
    }

    private func turnOn() {
        // Ask for notification permission only now, when the user wants it.
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            DispatchQueue.main.async {
                if granted {
                    self.schedule()
                } else {
                    self.turnOff()
                    self.showPermissionAlert = true
                }
            }
        }
    }

    func turnOff() {
        center.removePendingNotificationRequests(withIdentifiers: Self.allIdentifiers)
        center.removeDeliveredNotifications(withIdentifiers: Self.allIdentifiers)
        isOn = false
        endsAt = nil
        UserDefaults.standard.set(false, forKey: Self.enabledKey)
        UserDefaults.standard.removeObject(forKey: Self.endsAtKey)
    }

    // The user just signalled: count the next reminder from now.
    func restartFromNow() {
        guard isOn else { return }
        schedule()
    }

    // When the app comes back: drop the "on" state once the series has run
    // out, or if notifications were turned off in Settings meanwhile.
    func refresh() {
        if isOn, let endsAt, endsAt <= Date() {
            turnOff()
            return
        }
        guard isOn else { return }
        center.getNotificationSettings { settings in
            DispatchQueue.main.async {
                if settings.authorizationStatus == .denied {
                    self.turnOff()
                }
            }
        }
    }

    // MARK: Scheduling

    private static var allIdentifiers: [String] {
        (1...reminderCount).map { "\(idPrefix)\($0)" }
    }

    private func schedule() {
        center.removePendingNotificationRequests(withIdentifiers: Self.allIdentifiers)

        let interval = TimeInterval(Self.intervalMinutes * 60)
        for index in 1...Self.reminderCount {
            let content = UNMutableNotificationContent()
            content.categoryIdentifier = Self.categoryID
            content.sound = DebugAudio.isMuted ? nil : .default
            if index == Self.reminderCount {
                content.title = String(localized: "Last signal reminder")
                content.body = String(localized: "Tap to signal now. If you're still waiting, turn reminders on again in SOS Light.")
            } else {
                content.title = String(localized: "Time to signal")
                content.body = String(localized: "Tap for a 1-minute SOS round, then stay quiet and listen for a reply.")
            }
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval * Double(index), repeats: false)
            let request = UNNotificationRequest(identifier: "\(Self.idPrefix)\(index)", content: content, trigger: trigger)
            center.add(request)
        }

        let end = Date().addingTimeInterval(interval * Double(Self.reminderCount))
        isOn = true
        endsAt = end
        UserDefaults.standard.set(true, forKey: Self.enabledKey)
        UserDefaults.standard.set(end, forKey: Self.endsAtKey)
    }

    // MARK: UNUserNotificationCenterDelegate

    // Show the reminder even while the app is open.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        // A fake call rings on its own screen while the app is open; the
        // notification is only for when the phone is locked.
        if notification.request.content.categoryIdentifier == FakeCallStore.categoryID {
            completionHandler([])
            return
        }
        completionHandler([.banner, .list, .sound])
    }

    // Tapping the reminder (or "Signal Now") opens the app and runs one round.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let category = response.notification.request.content.categoryIdentifier
        if category == FakeCallStore.categoryID {
            DispatchQueue.main.async {
                switch response.actionIdentifier {
                case FakeCallStore.declineActionID, UNNotificationDismissActionIdentifier:
                    FakeCallStore.shared.end()
                case FakeCallStore.answerActionID:
                    FakeCallStore.shared.answer()
                default:
                    FakeCallStore.shared.ringNow()
                }
            }
            completionHandler()
            return
        }
        // Trip plans and quick check-ins share one store and one screen.
        if category == TripPlanStore.categoryID || category == TripPlanStore.quickCategoryID {
            DispatchQueue.main.async {
                switch response.actionIdentifier {
                case TripPlanStore.extendActionID, TripPlanStore.moreTimeActionID:
                    TripPlanStore.shared.extendByDefault()
                case TripPlanStore.backActionID, TripPlanStore.safeActionID:
                    TripPlanStore.shared.markBack()
                    SOSActionRouter.shared.request(.tripPlan)
                default:
                    SOSActionRouter.shared.request(.tripPlan)
                }
            }
            completionHandler()
            return
        }
        let isReminder = category == Self.categoryID
        let tapped = response.actionIdentifier == UNNotificationDefaultActionIdentifier
            || response.actionIdentifier == Self.signalActionID
        if isReminder && tapped {
            Task { @MainActor in
                SOSActionRouter.shared.request(.signalRound)
            }
        }
        completionHandler()
    }
}
