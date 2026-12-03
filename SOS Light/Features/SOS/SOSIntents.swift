//
//  SOSIntents.swift
//  SOS Light
//
//  Start SOS without hunting for the app: Siri ("Start SOS Light"),
//  Spotlight, the Shortcuts app, the Action button (iPhone 15 Pro and
//  later), and Control Center / Lock Screen via the system "Shortcut"
//  control on iOS 18.
//
//  Every intent opens the app: the torch, screen flash, loud tone and the
//  alarm siren only work while the app is in the foreground.
//

import Foundation
import AppIntents

// MARK: - Router (intent -> running UI)

enum SOSExternalAction: Equatable {
    case startSOS
    case stopSOS
    case sendLocation
    // From a signal reminder notification: one 1-minute SOS round.
    case signalRound
    // From a trip check-in notification: open the trip plan.
    case tripPlan
    // The loud alarm (see LoudAlarmView.swift), siren on at once.
    case alarm
}

// Intents can run before the SOS screen exists (cold launch from Siri), so
// the request is held here until ContentView picks it up.
@MainActor
final class SOSActionRouter: ObservableObject {
    static let shared = SOSActionRouter()

    @Published private(set) var pendingAction: SOSExternalAction?

    func request(_ action: SOSExternalAction) {
        pendingAction = action
    }

    // Returns the pending action once, then clears it.
    func consume() -> SOSExternalAction? {
        defer { pendingAction = nil }
        return pendingAction
    }
}

// MARK: - Intents

@available(iOS 16.0, *)
struct StartSOSIntent: AppIntent {
    static var title: LocalizedStringResource = "Start SOS Signal"
    static var description = IntentDescription("Opens SOS Light and starts flashing SOS with the torch and screen.")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        SOSActionRouter.shared.request(.startSOS)
        return .result()
    }
}

@available(iOS 16.0, *)
struct StopSOSIntent: AppIntent {
    static var title: LocalizedStringResource = "Stop SOS Signal"
    static var description = IntentDescription("Stops the SOS signal in SOS Light.")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        SOSActionRouter.shared.request(.stopSOS)
        return .result()
    }
}

@available(iOS 16.0, *)
struct SendMyLocationIntent: AppIntent {
    static var title: LocalizedStringResource = "Send My Location"
    static var description = IntentDescription("Opens SOS Light ready to text your location to your emergency contacts.")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        SOSActionRouter.shared.request(.sendLocation)
        return .result()
    }
}

@available(iOS 16.0, *)
struct SoundAlarmIntent: AppIntent {
    static var title: LocalizedStringResource = "Sound Loud Alarm"
    static var description = IntentDescription("Opens SOS Light and sounds a loud siren at once, to draw attention.")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        SOSActionRouter.shared.request(.alarm)
        return .result()
    }
}

// MARK: - App Shortcuts (available with no setup after install)

@available(iOS 16.0, *)
struct SOSLightShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartSOSIntent(),
            phrases: [
                "Start \(.applicationName)",
                "Start SOS with \(.applicationName)",
                "\(.applicationName) SOS",
                "Help me with \(.applicationName)"
            ],
            shortTitle: "Start SOS",
            systemImageName: "light.max"
        )
        AppShortcut(
            intent: SendMyLocationIntent(),
            phrases: [
                "Send my location with \(.applicationName)",
                "\(.applicationName) send my location"
            ],
            shortTitle: "Send My Location",
            systemImageName: "location.fill"
        )
        AppShortcut(
            intent: SoundAlarmIntent(),
            phrases: [
                "Sound alarm with \(.applicationName)",
                "\(.applicationName) alarm"
            ],
            shortTitle: "Sound Alarm",
            systemImageName: "megaphone.fill"
        )
        AppShortcut(
            intent: StopSOSIntent(),
            phrases: [
                "Stop \(.applicationName)",
                "Stop SOS with \(.applicationName)"
            ],
            shortTitle: "Stop SOS",
            systemImageName: "stop.fill"
        )
    }
}
