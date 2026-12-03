//
//  SOSToneGenerator.swift
//  SOS Light
//
//  Loud, whistle-like tone for audible SOS. Sound carries where light
//  can't — in daylight, through trees, or to someone who isn't looking.
//
//  - ~3.2 kHz: around where human hearing is most sensitive, and close to
//    the pitch of a rescue whistle, so it is perceived as loud for its power.
//  - Uses the .playback audio session so it still plays when the
//    Ring/Silent switch is set to silent.
//  - Short fade in/out on every pulse to avoid harsh clicks.
//

import AVFoundation

final class SOSToneGenerator {
    private let engine = AVAudioEngine()
    private var sourceNode: AVAudioSourceNode?

    // Shared with the real-time audio thread. Plain pointers (not Swift
    // properties) so the render block never touches `self` or allocates.
    private let targetGain = UnsafeMutablePointer<Float>.allocate(capacity: 1)
    private let currentGain = UnsafeMutablePointer<Float>.allocate(capacity: 1)
    private let phase = UnsafeMutablePointer<Double>.allocate(capacity: 1)

    private static let frequency: Double = 3150
    private static let fadeSeconds: Double = 0.006

    init() {
        targetGain.initialize(to: 0)
        currentGain.initialize(to: 0)
        phase.initialize(to: 0)
        configureGraph()
    }

    deinit {
        engine.stop()
        targetGain.deallocate()
        currentGain.deallocate()
        phase.deallocate()
    }

    private func configureGraph() {
        let output = engine.outputNode
        let hardwareFormat = output.inputFormat(forBus: 0)
        let sampleRate = hardwareFormat.sampleRate > 0 ? hardwareFormat.sampleRate : 44_100
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else { return }

        let target = targetGain
        let gain = currentGain
        let phasePointer = phase
        let phaseStep = 2 * Double.pi * Self.frequency / sampleRate
        let gainStep = Float(1.0 / (Self.fadeSeconds * sampleRate))

        let node = AVAudioSourceNode(format: format) { _, _, frameCount, audioBufferList -> OSStatus in
            let buffers = UnsafeMutableAudioBufferListPointer(audioBufferList)
            let goal = target.pointee
            var level = gain.pointee
            var currentPhase = phasePointer.pointee

            for frame in 0..<Int(frameCount) {
                if level < goal {
                    level = min(goal, level + gainStep)
                } else if level > goal {
                    level = max(goal, level - gainStep)
                }
                // Sine plus a little third harmonic, then soft-clipped: a
                // brighter, more piercing tone than a pure sine at the same peak.
                // Peak of raw is ~0.92; normalize so the output peaks at 0.98
                // (as loud as possible without clipping).
                let raw = sin(currentPhase) + 0.3 * sin(3 * currentPhase)
                let shaped = Float(0.98 * tanh(1.6 * raw) / tanh(1.6 * 0.9202))
                let sample = shaped * level

                for buffer in buffers {
                    buffer.mData?.assumingMemoryBound(to: Float.self)[frame] = sample
                }

                currentPhase += phaseStep
                if currentPhase > 2 * Double.pi { currentPhase -= 2 * Double.pi }
            }

            gain.pointee = level
            phasePointer.pointee = currentPhase
            return noErr
        }

        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
        engine.mainMixerNode.outputVolume = DebugAudio.volume // 1, except in a muted debug run
        sourceNode = node
    }

    // Starts the audio session + engine (silent). Safe to call repeatedly;
    // also recovers after an interruption such as a phone call.
    func prepare() {
        guard !engine.isRunning else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [])
            try session.setActive(true)
            try engine.start()
        } catch {
            // No audio available (e.g. during a call). Light signal continues.
        }
    }

    func setTone(on: Bool) {
        if on { prepare() }
        targetGain.pointee = on ? 1 : 0
    }

    func shutdown() {
        targetGain.pointee = 0
        currentGain.pointee = 0
        guard engine.isRunning else { return }
        engine.stop()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    // Current system volume (0...1), so the UI can ask the user to turn it up.
    static var systemVolume: Float {
        AVAudioSession.sharedInstance().outputVolume
    }
}
