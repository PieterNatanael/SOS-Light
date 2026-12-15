//
//  SOSViewModel.swift
//  SOS Light
//
//  Extracted from ContentView for maintainability.
//

import SwiftUI
import UIKit

private enum SOSConstants {
    static let pulseInterval: TimeInterval = 0.5
    static let restartDelay: TimeInterval = 3.0
    // Low Power: same Morse pattern, longer rest between rounds. The torch is
    // lit ~7.5 s per round, so duty drops from ~44% (3 s rest) to ~26%.
    static let lowPowerRestartDelay: TimeInterval = 15.0
}

@MainActor
final class SOSViewModel: ObservableObject {
    @Published var isSOSActive = false
    /// When the current broadcast began (nil while idle), for the elapsed time.
    @Published private(set) var startedAt: Date?
    @Published var screenColor: Color = .black
    // On by default (since December 2026): a loud tone helps rescuers find
    // you. It can be switched off on the SOS tab or in Settings, for times
    // when a sound would be dangerous (hiding from a threat). The choice is
    // remembered across launches.
    @Published var isSoundOn: Bool = SOSViewModel.storedSoundOn {
        didSet {
            UserDefaults.standard.set(isSoundOn, forKey: Self.soundDefaultsKey)
            guard isSOSActive else { return }
            if isSoundOn {
                signalService.prepareSound()
            } else {
                signalService.stopSound()
            }
        }
    }

    static let soundDefaultsKey = "SOS.isSoundOn"
    /// Sound is on until the person switches it off.
    static let soundOnByDefault = true

    /// The saved Sound choice, or the default if it was never changed.
    static var storedSoundOn: Bool {
        UserDefaults.standard.object(forKey: soundDefaultsKey) as? Bool ?? soundOnByDefault
    }

    // Low Power SOS: torch + optional tone only. The screen stays black and is
    // dimmed to minimum (a full-brightness white flash is one of the biggest
    // drains), and the rest between rounds is longer. Remembered across launches.
    @Published var isLowPowerMode: Bool = UserDefaults.standard.bool(forKey: SOSViewModel.lowPowerDefaultsKey) {
        didSet {
            UserDefaults.standard.set(isLowPowerMode, forKey: Self.lowPowerDefaultsKey)
            guard isSOSActive else { return }
            if isLowPowerMode {
                screenColor = .black
                ScreenBrightness.dim()
            } else {
                ScreenBrightness.restore()
            }
        }
    }

    static let lowPowerDefaultsKey = "SOS.isLowPowerMode"

    // Plain torch: steady light until switched off. SOS takes the torch over
    // while it broadcasts, so the switch turns off when SOS starts.
    @Published private(set) var isTorchOn = false
    var hasTorch: Bool { signalService.hasTorch }

    func setTorch(on: Bool) {
        guard !isSOSActive else { return }
        signalService.setFlash(on: on)
        // Read it back: the torch can be busy (another app has the camera).
        isTorchOn = signalService.isTorchOn
    }

    /// Follow changes made outside the app, e.g. from Control Center.
    func refreshTorch() {
        guard !isSOSActive else { return }
        isTorchOn = signalService.isTorchOn
    }

    private var restartDelay: TimeInterval {
        isLowPowerMode ? SOSConstants.lowPowerRestartDelay : SOSConstants.restartDelay
    }

    // A single cancellable task drives the whole broadcast loop (pattern +
    // pause + repeat). Previously the restart timer was never stored, so a
    // quick Stop → Start could leave an orphaned sequence flashing alongside
    // the new one — and still flashing after Stop.
    private var broadcastTask: Task<Void, Never>?
    private var defaultsObserver: NSObjectProtocol?
    private let signalService: SOSSignalService

    init(signalService: SOSSignalService = SOSSignalService()) {
        self.signalService = signalService
        // Settings changes Sound / Low Power through UserDefaults; follow it
        // so the SOS screen and Settings always agree.
        defaultsObserver = NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.syncFromDefaults() }
        }
    }

    private func syncFromDefaults() {
        let sound = Self.storedSoundOn
        if sound != isSoundOn { isSoundOn = sound }
        let lowPower = UserDefaults.standard.bool(forKey: Self.lowPowerDefaultsKey)
        if lowPower != isLowPowerMode { isLowPowerMode = lowPower }
    }

    func toggleSOS() {
        if isSOSActive {
            stopSOS()
        } else {
            startSOS()
        }
    }

    // Timing matches the original: one pulse every 0.5s, then a 3s pause
    // (after the final 0.5s off-pulse) before the pattern repeats.
    func startSOS() {
        broadcastTask?.cancel()
        if !isSOSActive { startedAt = Date() }
        isSOSActive = true
        isTorchOn = false
        // Lets SOS Relax drop its daily limit and sales prompts for a while.
        EmergencyContext.markSOSUsed()
        // Next signal reminder (if on) comes 10 minutes after this signal.
        SignalReminderService.shared.restartFromNow()
        // Keep the screen awake: if the phone auto-locks, the screen flash
        // stops and the app is suspended mid-signal.
        UIApplication.shared.isIdleTimerDisabled = true
        if isLowPowerMode {
            ScreenBrightness.dim()
        }
        if isSoundOn {
            signalService.prepareSound()
        }

        let sequence = makeSOSSequence()
        broadcastTask = Task { [weak self] in
            while !Task.isCancelled {
                for value in sequence {
                    guard let self, !Task.isCancelled else { return }
                    self.emit(value)
                    try? await Task.sleep(nanoseconds: Self.nanoseconds(SOSConstants.pulseInterval))
                }
                // Rest in short steps so switching Low Power on/off takes
                // effect within half a second instead of after a long pause.
                var rested: TimeInterval = 0
                while !Task.isCancelled, let self, rested < self.restartDelay {
                    try? await Task.sleep(nanoseconds: Self.nanoseconds(SOSConstants.pulseInterval))
                    rested += SOSConstants.pulseInterval
                }
            }
        }
    }

    private func emit(_ value: Bool) {
        signalService.setFlash(on: value)
        toggleScreen(on: value && !isLowPowerMode)
        // Tone follows the light exactly: on for the whole dot/dash, off in gaps.
        signalService.setSound(on: value && isSoundOn)
    }

    private static func nanoseconds(_ seconds: TimeInterval) -> UInt64 {
        UInt64(seconds * 1_000_000_000)
    }

    // Flatten the Morse SOS pattern into a timed sequence of on/off pulses.
    func makeSOSSequence() -> [Bool] {
        let morseDot = [true]
        let morseDash = [true, true, true]
        let morseSOS: [[Bool]] = [morseDot, morseDot, morseDot, morseDash, morseDash, morseDash, morseDot, morseDot, morseDot]
        var sequence = [Bool]()

        for morseSignal in morseSOS {
            sequence.append(contentsOf: morseSignal)
            sequence.append(false)
        }

        return sequence
    }

    // Stop any active SOS output and reset the visual state back to idle.
    func stopSOS() {
        broadcastTask?.cancel()
        broadcastTask = nil
        isSOSActive = false
        startedAt = nil
        signalService.turnOffFlash()
        signalService.stopSound()
        screenColor = .black
        UIApplication.shared.isIdleTimerDisabled = false
        ScreenBrightness.restore()
    }

    // The screen flashes by swapping between the two high-contrast background colors.
    func toggleScreen(on: Bool) {
        screenColor = on ? .white : .black
    }
}

// MARK: - Screen brightness (Low Power SOS)

@MainActor
enum ScreenBrightness {
    private static var savedBrightness: CGFloat?

    private static var screen: UIScreen? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?.screen
    }

    // Dim to minimum, remembering the user's level to put back later.
    static func dim() {
        guard let screen else { return }
        if savedBrightness == nil {
            savedBrightness = screen.brightness
        }
        screen.brightness = 0
    }

    static func restore() {
        guard let saved = savedBrightness else { return }
        screen?.brightness = saved
        savedBrightness = nil
    }
}

// MARK: - Battery

@MainActor
final class BatteryMonitor: ObservableObject {
    @Published private(set) var level: Float = -1 // -1 = unknown (Simulator)
    @Published private(set) var isCharging = false
    @Published private(set) var isSystemLowPowerMode = ProcessInfo.processInfo.isLowPowerModeEnabled

    private var observers: [NSObjectProtocol] = []

    init() {
        let device = UIDevice.current
        device.isBatteryMonitoringEnabled = true
        update()

        let center = NotificationCenter.default
        for name in [UIDevice.batteryLevelDidChangeNotification,
                     UIDevice.batteryStateDidChangeNotification,
                     Notification.Name.NSProcessInfoPowerStateDidChange] {
            observers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in self?.update() }
            })
        }
    }

    deinit {
        observers.forEach { NotificationCenter.default.removeObserver($0) }
    }

    private func update() {
        let device = UIDevice.current
        level = device.batteryLevel
        isCharging = device.batteryState == .charging || device.batteryState == .full
        isSystemLowPowerMode = ProcessInfo.processInfo.isLowPowerModeEnabled
    }

    var percentText: String? {
        level >= 0 ? String(localized: "\(Int((level * 100).rounded()))%") : nil
    }

    // Worth suggesting Low Power SOS: battery under 20% and not charging,
    // or iOS Low Power Mode is already on.
    var shouldSuggestLowPower: Bool {
        (level >= 0 && level < 0.2 && !isCharging) || isSystemLowPowerMode
    }
}
