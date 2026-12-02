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

    private static let phases: [Phase] = [
        Phase(label: "Breathe in", seconds: 4, scale: 1.0),
        Phase(label: "Hold", seconds: 4, scale: 1.0),
        Phase(label: "Breathe out", seconds: 4, scale: 0.55),
        Phase(label: "Hold", seconds: 4, scale: 0.55)
    ]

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
                Circle()
                    .stroke(Color.white.opacity(0.15), lineWidth: 1)
                    .frame(width: 220, height: 220)
                Circle()
                    .fill(theme.isMidnight ? theme.accent.opacity(isRunning ? 0.35 : 0.16) : Color.white.opacity(isRunning ? 0.14 : 0.08))
                    .frame(width: 220, height: 220)
                    .scaleEffect(circleScale)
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
                Picker("Length", selection: $sessionMinutes) {
                    ForEach(Self.sessionOptions, id: \.self) { minutes in
                        Text("\(minutes) min").tag(minutes)
                    }
                }
                .pickerStyle(SegmentedPickerStyle())
                .colorScheme(.dark)
                .frame(maxWidth: 240)
            } else {
                Text("\(sessionSecondsLeft / 60):\(String(format: "%02d", sessionSecondsLeft % 60)) left")
                    .font(.footnote.monospacedDigit())
                    .foregroundColor(theme.textSecondary)
            }

            Button(action: { isRunning ? stop(completed: false) : start() }) {
                Text(isRunning ? "Stop" : "Start Breathing")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(isRunning ? Color.clear : theme.accent)
                    .foregroundColor(isRunning ? .white : theme.onAccent)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.white.opacity(isRunning ? 0.8 : 0), lineWidth: 1.5)
                    )
                    .cornerRadius(12)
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
        if isRunning { return Self.phases[phaseIndex].label }
        return finished ? "Well done" : "Box breathing"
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
                    enterPhase((phaseIndex + 1) % Self.phases.count)
                }
            }
        }
    }

    private func enterPhase(_ index: Int) {
        phaseIndex = index
        let phase = Self.phases[index]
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
        }
    }
}
