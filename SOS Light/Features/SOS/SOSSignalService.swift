//
//  SOSSignalService.swift
//  SOS Light
//
//  Handles hardware side effects used by SOS broadcasting.
//

import AVFoundation

final class SOSSignalService {
    // Lazy so the audio engine is only built when sound is first used.
    private lazy var toneGenerator = SOSToneGenerator()

    // Torch control is isolated here so view models only orchestrate state/timing.
    func setFlash(on: Bool) {
        guard let device = AVCaptureDevice.default(for: .video), device.hasTorch else { return }
        // Setting torchMode without holding the configuration lock raises an
        // exception and crashes the app (e.g. when another app owns the camera),
        // so skip this pulse instead — the screen flash still carries the signal.
        do {
            try device.lockForConfiguration()
        } catch {
            return
        }
        defer { device.unlockForConfiguration() }
        let mode: AVCaptureDevice.TorchMode = on ? .on : .off
        if device.isTorchModeSupported(mode) {
            device.torchMode = mode
        }
    }

    /// False in the Simulator and on devices without a torch.
    var hasTorch: Bool {
        AVCaptureDevice.default(for: .video)?.hasTorch ?? false
    }

    /// What the torch is really doing (Control Center can change it too).
    var isTorchOn: Bool {
        AVCaptureDevice.default(for: .video)?.torchMode == .on
    }

    // Always turn the torch off explicitly when SOS stops.
    func turnOffFlash() {
        setFlash(on: false)
    }

    // Loud tone in step with the light (plays even in silent mode).
    func prepareSound() {
        toneGenerator.prepare()
    }

    func setSound(on: Bool) {
        toneGenerator.setTone(on: on)
    }

    func stopSound() {
        toneGenerator.shutdown()
    }
}
