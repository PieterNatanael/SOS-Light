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
}

@MainActor
final class SOSViewModel: ObservableObject {
    @Published var isSOSActive = false
    @Published var screenColor: Color = .black
    // Off by default on purpose: in some emergencies (hiding from a threat)
    // a loud sound is dangerous. The choice is remembered across launches.
    @Published var isSoundOn: Bool = UserDefaults.standard.bool(forKey: SOSViewModel.soundDefaultsKey) {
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

    private static let soundDefaultsKey = "SOS.isSoundOn"

    // A single cancellable task drives the whole broadcast loop (pattern +
    // pause + repeat). Previously the restart timer was never stored, so a
    // quick Stop → Start could leave an orphaned sequence flashing alongside
    // the new one — and still flashing after Stop.
    private var broadcastTask: Task<Void, Never>?
    private let signalService: SOSSignalService

    init(signalService: SOSSignalService = SOSSignalService()) {
        self.signalService = signalService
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
        isSOSActive = true
        // Keep the screen awake: if the phone auto-locks, the screen flash
        // stops and the app is suspended mid-signal.
        UIApplication.shared.isIdleTimerDisabled = true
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
                try? await Task.sleep(nanoseconds: Self.nanoseconds(SOSConstants.restartDelay))
            }
        }
    }

    private func emit(_ value: Bool) {
        signalService.setFlash(on: value)
        toggleScreen(on: value)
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
        signalService.turnOffFlash()
        signalService.stopSound()
        screenColor = .black
        UIApplication.shared.isIdleTimerDisabled = false
    }

    // The screen flashes by swapping between the two high-contrast background colors.
    func toggleScreen(on: Bool) {
        screenColor = on ? .white : .black
    }
}
