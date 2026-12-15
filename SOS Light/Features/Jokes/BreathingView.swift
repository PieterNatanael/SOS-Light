//
//  BreathingView.swift
//  SOS Light
//
//  Box breathing (in 4 · hold 4 · out 4 · hold 4) to calm panic while
//  waiting. Dark screen and gentle haptics on every phase change, so it
//  can be followed with eyes closed. Sessions end on their own after a few
//  minutes so they don't quietly drain the battery.
//

import SwiftUI
import UIKit

struct BreathingView: View {
    @CurrentTheme private var theme
    private struct Phase {
        let label: String
        let seconds: Int
        let scale: CGFloat
    }

    // Box breathing is free. 4-7-8 and Calm are Supporter extras.
    private enum Pattern: String, CaseIterable, Identifiable {
        case box = "Box"
        case relax = "4-7-8"
        case calm = "Calm"

        var id: String { rawValue }
        var requiresSupporter: Bool { self != .box }

        /// The word on the key; the rawValue stays the id.
        var name: String {
            switch self {
            case .box: return String(localized: "Box")
            case .relax: return "4-7-8"
            case .calm: return String(localized: "Calm")
            }
        }

        var title: String {
            switch self {
            case .box: return String(localized: "Box breathing")
            case .relax: return String(localized: "4-7-8 breathing")
            case .calm: return String(localized: "Calm breathing")
            }
        }

        var phases: [Phase] {
            switch self {
            case .box:
                return [Phase(label: String(localized: "Breathe in"), seconds: 4, scale: 1.0),
                        Phase(label: String(localized: "Hold"), seconds: 4, scale: 1.0),
                        Phase(label: String(localized: "Breathe out"), seconds: 4, scale: 0.55),
                        Phase(label: String(localized: "Hold"), seconds: 4, scale: 0.55)]
            case .relax:
                return [Phase(label: String(localized: "Breathe in"), seconds: 4, scale: 1.0),
                        Phase(label: String(localized: "Hold"), seconds: 7, scale: 1.0),
                        Phase(label: String(localized: "Breathe out"), seconds: 8, scale: 0.55)]
            case .calm:
                // Slow, longer out-breath (about 6 breaths a minute).
                return [Phase(label: String(localized: "Breathe in"), seconds: 4, scale: 1.0),
                        Phase(label: String(localized: "Breathe out"), seconds: 6, scale: 0.55)]
            }
        }
    }

    @State private var pattern: Pattern = .box
    @State private var showSupport = false
    @ObservedObject private var store = SubscriptionManager.shared

    private var phases: [Phase] { pattern.phases }

    private static let sessionOptions = [1, 3, 5] // minutes

    @State private var isRunning = false
    @State private var phaseIndex = 0
    @State private var secondsLeft = 4
    @State private var circleScale: CGFloat = 0.55
    @State private var sessionMinutes = 3
    @State private var sessionSecondsLeft = 0
    @State private var finished = false
    @State private var sessionTask: Task<Void, Never>?
    @State private var idleTimerWasDisabled = false

    var body: some View {
        let palette = TactilePalette.idle(theme)
        VStack(spacing: 14) {
            // The lamp: its amber glow swells as you breathe in.
            BeaconBreathDial(palette: palette, diameter: 228, level: circleScale, running: isRunning) {
                VStack(spacing: 4) {
                    Text(centerTitle)
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .beaconInk(palette)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                    if isRunning {
                        Text("\(secondsLeft)")
                            .font(.system(size: 34, weight: .black, design: .monospaced))
                            .beaconInk(palette)
                            .monospacedDigit()
                    }
                }
            }
            .padding(.vertical, 4)
            .accessibilityElement(children: .combine)

            if !isRunning {
                patternPicker
                HStack(spacing: 6) {
                    ForEach(Self.sessionOptions, id: \.self) { minutes in
                        BeaconTrayKey(title: String(localized: "\(minutes) min"), palette: palette, height: 38,
                                      latched: sessionMinutes == minutes) {
                            UISelectionFeedbackGenerator().selectionChanged()
                            sessionMinutes = minutes
                        }
                    }
                }
                .beaconTray(palette)
                .accessibilityElement(children: .contain)
                .accessibilityLabel("Length")
            } else {
                BeaconScreen(palette: palette) {
                    BeaconScreenHeader(title: pattern.title,
                                       trailing: String(localized: "\(sessionSecondsLeft / 60):\(String(format: "%02d", sessionSecondsLeft % 60)) left"),
                                       rule: false, palette: palette)
                }
            }

            BeaconTrayKey(systemImage: isRunning ? "stop.fill" : "play.fill",
                          title: isRunning ? String(localized: "Stop") : String(localized: "Start breathing"),
                          palette: palette, height: 52, latched: isRunning) {
                if isRunning { stop(completed: false) } else { start() }
            }
            .beaconTray(palette)

            if finished && !isRunning && GoodMoments.canMentionSupport {
                Button(action: { showSupport = true }) {
                    Label("Feeling calmer? Leave a tip", systemImage: "heart")
                        .font(.subheadline.bold())
                        .foregroundColor(palette.flat ? palette.glyph : palette.accent)
                }
            }

            Text("Follow the light, or close your eyes and follow the gentle vibrations. Slow breathing helps your body calm down.")
                .font(.footnote)
                .foregroundColor(palette.label.opacity(0.8))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .onDisappear {
            stop(completed: false)
        }
    }

    private var centerTitle: String {
        if isRunning { return phases[phaseIndex].label }
        return finished ? String(localized: "Well done") : pattern.title
    }

    private var patternPicker: some View {
        let palette = TactilePalette.idle(theme)
        return HStack(spacing: 6) {
            ForEach(Pattern.allCases) { option in
                let locked = option.requiresSupporter && !store.isSupporter
                BeaconTrayKey(systemImage: locked ? "lock.fill" : nil, title: option.name,
                              palette: palette, height: 42, latched: pattern == option) {
                    if locked { showSupport = true } else { pattern = option; finished = false }
                }
                .accessibilityLabel(locked ? String(localized: "\(option.title), Supporter extra") : option.title)
            }
        }
        .beaconTray(palette)
        .sheet(isPresented: $showSupport) { SOSRelaxSubscriptionView(isPresented: $showSupport) }
    }

    private func start() {
        finished = false
        isRunning = true
        sessionSecondsLeft = sessionMinutes * 60
        // Keep the screen on for the session (it ends by itself). Remember
        // the previous state so an active SOS keeps its screen-awake setting.
        idleTimerWasDisabled = UIApplication.shared.isIdleTimerDisabled
        UIApplication.shared.isIdleTimerDisabled = true
        enterPhase(0)

        sessionTask?.cancel()
        sessionTask = Task { @MainActor in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard !Task.isCancelled, isRunning else { return }
                sessionSecondsLeft -= 1
                if sessionSecondsLeft <= 0 {
                    stop(completed: true)
                    return
                }
                secondsLeft -= 1
                if secondsLeft <= 0 {
                    enterPhase((phaseIndex + 1) % phases.count)
                }
            }
        }
    }

    private func enterPhase(_ index: Int) {
        phaseIndex = index
        let phase = phases[index]
        secondsLeft = phase.seconds
        withAnimation(.easeInOut(duration: Double(phase.seconds))) {
            circleScale = phase.scale
        }
        // A firmer tap for in/out, a light one for holds.
        let style: UIImpactFeedbackGenerator.FeedbackStyle = phase.label == String(localized: "Hold") ? .light : .medium
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }

    private func stop(completed: Bool) {
        guard isRunning else { return }
        sessionTask?.cancel()
        sessionTask = nil
        isRunning = false
        finished = completed
        UIApplication.shared.isIdleTimerDisabled = idleTimerWasDisabled
        withAnimation(.easeInOut(duration: 1)) {
            circleScale = 0.55
        }
        if completed {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            GoodMoments.celebrate()
        }
    }
}
