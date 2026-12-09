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

        var title: String {
            switch self {
            case .box: return "Box breathing"
            case .relax: return "4-7-8 breathing"
            case .calm: return "Calm breathing"
            }
        }

        var phases: [Phase] {
            switch self {
            case .box:
                return [Phase(label: "Breathe in", seconds: 4, scale: 1.0),
                        Phase(label: "Hold", seconds: 4, scale: 1.0),
                        Phase(label: "Breathe out", seconds: 4, scale: 0.55),
                        Phase(label: "Hold", seconds: 4, scale: 0.55)]
            case .relax:
                return [Phase(label: "Breathe in", seconds: 4, scale: 1.0),
                        Phase(label: "Hold", seconds: 7, scale: 1.0),
                        Phase(label: "Breathe out", seconds: 8, scale: 0.55)]
            case .calm:
                // Slow, longer out-breath (about 6 breaths a minute).
                return [Phase(label: "Breathe in", seconds: 4, scale: 1.0),
                        Phase(label: "Breathe out", seconds: 6, scale: 0.55)]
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
        VStack(spacing: 18) {
            ZStack {
                if theme.isModern {
                    // A raised cap that swells and settles in its pocket.
                    let palette = TactilePalette.idle(theme)
                    Circle()
                        .fill(palette.wellFill)
                        .overlay(Circle().strokeBorder(
                            LinearGradient(colors: [Color.black.opacity(0.5), .clear, Color.white.opacity(0.1)],
                                           startPoint: .top, endPoint: .bottom),
                            lineWidth: 2))
                        .frame(width: 226, height: 226)
                    ZStack {
                        Circle().fill(palette.capSide).offset(y: 5)
                        Circle()
                            .fill(palette.cap)
                            .overlay(Circle().strokeBorder(
                                LinearGradient(colors: [Color.white.opacity(0.28), .clear, Color.black.opacity(0.2)],
                                               startPoint: .top, endPoint: .bottom),
                                lineWidth: 1.5))
                            .overlay(Circle().strokeBorder(palette.accent, lineWidth: 3).padding(5)
                                        .opacity(isRunning ? 1 : 0))
                    }
                    .frame(width: 206, height: 206)
                    // Full size at rest; during a session it swells and
                    // settles but never gets too small for the words inside.
                    .scaleEffect(isRunning ? 0.35 + 0.65 * circleScale : 1)
                } else {
                    Circle()
                        .stroke(Color.white.opacity(0.15), lineWidth: 1)
                        .frame(width: 220, height: 220)
                    Circle()
                        .fill(Color.white.opacity(isRunning ? 0.14 : 0.08))
                        .frame(width: 220, height: 220)
                        .scaleEffect(circleScale)
                }
                VStack(spacing: 6) {
                    Text(centerTitle)
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                    if isRunning {
                        Text("\(secondsLeft)")
                            .font(.system(size: 34, weight: .black, design: .rounded))
                            .foregroundColor(theme.textSecondary)
                            .monospacedDigit()
                    }
                }
            }
            .frame(height: 230)
            .accessibilityElement(children: .combine)

            if !isRunning {
                patternPicker
                TactileSegmented(options: Self.sessionOptions.map { ($0, "\($0) min") },
                                 selection: $sessionMinutes, theme: theme)
                    .frame(maxWidth: 260)
                    .accessibilityLabel("Length")
            } else {
                Text("\(sessionSecondsLeft / 60):\(String(format: "%02d", sessionSecondsLeft % 60)) left")
                    .font(.footnote.monospacedDigit())
                    .foregroundColor(theme.textSecondary)
            }

            if isRunning {
                Button(action: { stop(completed: false) }) { Text("Stop") }
                    .buttonStyle(ThemedSecondaryButtonStyle(theme: theme))
            } else {
                Button(action: start) { Text("Start Breathing") }
                    .buttonStyle(ThemedPrimaryButtonStyle(theme: theme))
            }

            if finished && !isRunning && GoodMoments.canMentionSupport {
                Button(action: { showSupport = true }) {
                    Label("Feeling calmer? Leave a tip", systemImage: "heart")
                        .font(.subheadline.bold())
                        .foregroundColor(theme.accent)
                }
            }

            Text("Follow the circle, or close your eyes and follow the gentle vibrations. Slow breathing helps your body calm down.")
                .font(.footnote)
                .foregroundColor(theme.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .onDisappear {
            stop(completed: false)
        }
    }

    private var centerTitle: String {
        if isRunning { return phases[phaseIndex].label }
        return finished ? "Well done" : pattern.title
    }

    private var patternPicker: some View {
        HStack(spacing: 8) {
            ForEach(Pattern.allCases) { option in
                let locked = option.requiresSupporter && !store.isSupporter
                Button(action: {
                    if locked { showSupport = true } else { pattern = option; finished = false }
                }) {
                    HStack(spacing: 4) {
                        if locked { Image(systemName: "lock.fill").font(.caption2) }
                        Text(option.rawValue)
                    }
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                }
                // The chosen pattern is the light key, the others dark.
                .buttonStyle(TactileChipStyle(theme: theme, main: pattern == option))
                .accessibilityAddTraits(pattern == option ? .isSelected : [])
                .accessibilityLabel("\(option.title)\(locked ? ", Supporter extra" : "")")
            }
        }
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
        let style: UIImpactFeedbackGenerator.FeedbackStyle = phase.label == "Hold" ? .light : .medium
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
