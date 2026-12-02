//
//  SOSSignalService.swift
//  SOS Light
//
//  Handles hardware side effects used by SOS broadcasting.
//

import AVFoundation

final class SOSSignalService {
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

    // Always turn the torch off explicitly when SOS stops.
    func turnOffFlash() {
        setFlash(on: false)
    }

    // Play the existing system sound used by SOS Light.
    func playSound() {
        AudioServicesPlaySystemSound(1033)
    }
}
