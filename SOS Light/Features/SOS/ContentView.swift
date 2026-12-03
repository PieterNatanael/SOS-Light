//
//  ContentView.swift
//  SOS Light
//
//  Created by Pieter Yoshua Natanael on 11/06/24.
//
//SOS Light is designed to maximize the chances of getting help in emergency situations, both indoors and outdoors, for users of all ages. With a simple tap, the app activates your screen and camera flash to blink a Morse code: SOS
//link Apple store :https://apps.apple.com/app/s0s-light/id6504213303

import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = SOSViewModel()
    @StateObject private var battery = BatteryMonitor()
    @State private var pulse = false
    @State private var showSendLocation = false
    @State private var showEmergencyCall = false
    @State private var showGuide = false
    @State private var showTripPlan = false
    @ObservedObject private var trips = TripPlanStore.shared
    @AppStorage("EmergencyCall.region") private var emergencyRegion = ""
    @CurrentTheme private var theme
    // Requests from Siri / Shortcuts / Action button (see SOSIntents.swift).
    @ObservedObject private var actionRouter = SOSActionRouter.shared
    @ObservedObject private var reminders = SignalReminderService.shared
    // A round started from a signal reminder stops itself after a minute.
    @State private var signalRoundTask: Task<Void, Never>?
    @State private var isSignalRound = false
    @State private var roundJustEnded = false
    private static let signalRoundSeconds: UInt64 = 60
    @Environment(\.scenePhase) private var scenePhase
    
    var body: some View {
        GeometryReader { geometry in
            // Short screens (iPhone SE, ~600pt usable): tighter spacing and a
            // smaller dial so the hint text below never gets cut off.
            let compact = geometry.size.height < 640
            VStack(spacing: compact ? 9 : 22) {
                HStack(spacing: 8) {
                    Text(theme.label("SOS Light"))
                        .font(theme.titleFont(theme.isModern ? 30 : 32))
                        .tracking(theme.isModern ? 0 : 2)
                        .foregroundColor(fg)
                    Spacer()
                    Button(action: { showGuide = true }) {
                        Image(systemName: "book")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundColor(midnightIdle ? theme.textSecondary : fg)
                            .frame(width: 44, height: 44)
                            .overlay(
                                Circle()
                                    .stroke(midnightIdle ? Color.clear : fg.opacity(0.45), lineWidth: 1)
                            )
                    }
                    .accessibilityLabel("Survival guide")
                    .accessibilityHint("Offline survival steps")
                    .sheet(isPresented: $showGuide) {
                        SurvivalGuideView(isPresented: $showGuide)
                    }
                    SettingsButton(tint: fg)
                }
                // The GeometryReader already sits inside the safe area, so this
                // is only the gap below the status bar (same as the other tabs).
                .padding(.top, 16)

                // With the spacer at the bottom, this centres the controls in
                // whatever room a tall screen has left; on short screens both
                // collapse.
                Spacer(minLength: 0)

                VStack(spacing: 10) {
                    statusLabel

                    HStack(spacing: 10) {
                        Circle()
                            .fill(midnightIdle ? theme.accent : fg)
                            .frame(width: 8, height: 8)
                            .opacity(viewModel.isSOSActive ? (pulse ? 0.25 : 1.0) : 0.35)

                        Text(theme.label(viewModel.isSOSActive ? "SOS active" : "SOS inactive"))
                            .font(theme.buttonFont(24))
                            .foregroundColor(fg)
                    }

                    HStack(spacing: compact ? 6 : 8) {
                        modeToggle(
                            title: theme.label("Sound"),
                            systemImage: viewModel.isSoundOn ? "speaker.wave.3.fill" : "speaker.slash.fill",
                            isOn: viewModel.isSoundOn,
                            hint: "Plays a loud tone with the light signal, even in silent mode"
                        ) {
                            viewModel.isSoundOn.toggle()
                        }
                        modeToggle(
                            title: theme.label("Low power"),
                            systemImage: viewModel.isLowPowerMode ? "battery.25" : "battery.100",
                            isOn: viewModel.isLowPowerMode,
                            hint: "Torch only with a dim screen and longer pauses, so the signal lasts longer"
                        ) {
                            viewModel.isLowPowerMode.toggle()
                        }
                        modeToggle(
                            title: theme.label("Remind"),
                            systemImage: reminders.isOn ? "bell.fill" : "bell.slash",
                            isOn: reminders.isOn,
                            hint: "Notifies you every \(SignalReminderService.intervalMinutes) minutes that it's time to signal, so you can lock your phone in between"
                        ) {
                            reminders.setOn(!reminders.isOn)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }

                ZStack {
                    Circle()
                        .stroke(midnightIdle ? theme.accent.opacity(0.18) : fg.opacity(0.2), lineWidth: 1)
                        .frame(width: compact ? 188 : 240, height: compact ? 188 : 240)

                    Circle()
                        .stroke(midnightIdle ? theme.accent.opacity(0.35) : fg.opacity(0.35), lineWidth: 2)
                        .frame(width: compact ? 166 : 210, height: compact ? 166 : 210)
                        .scaleEffect(viewModel.isSOSActive && pulse ? 1.08 : 1.0)
                        .opacity(viewModel.isSOSActive ? 1 : 0.5)
                        .animation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: pulse)

                    Button(action: {
                        endSignalRound()
                        roundJustEnded = false
                        viewModel.toggleSOS()
                    }) {
                        Text(theme.label(viewModel.isSOSActive ? "Stop SOS" : "Start SOS"))
                            .font(theme.buttonFont(22))
                            .tracking(theme.isModern ? 0 : 1)
                            .frame(width: compact ? 136 : 170, height: compact ? 136 : 170)
                            .background(dialFill)
                            .foregroundColor(dialText)
                            .clipShape(Circle())
                            .overlay(
                                Circle()
                                    .stroke(midnightIdle ? Color.clear : fg, lineWidth: 2)
                            )
                    }
                    .shadow(color: (midnightIdle ? theme.accent : fg).opacity(midnightIdle ? 0.3 : 0.15), radius: 14, x: 0, y: 6)
                }

                HStack(spacing: 10) {
                    actionButton(title: theme.label("Send location"), systemImage: "location.fill") {
                        showSendLocation = true
                    }
                    .accessibilityHint("Opens a text message with your location for your emergency contacts")

                    actionButton(title: theme.label("Call \(emergencyNumber)"), systemImage: "phone.fill") {
                        showEmergencyCall = true
                    }
                    .accessibilityLabel("Call emergency services, \(emergencyNumber)")
                    .accessibilityHint("Shows your local emergency numbers")
                }
                .frame(maxWidth: 340)
                .sheet(isPresented: $showSendLocation) {
                    SendLocationView(isPresented: $showSendLocation)
                }
                .background(
                    EmptyView()
                        .sheet(isPresented: $showEmergencyCall) {
                            EmergencyCallView(isPresented: $showEmergencyCall)
                        }
                )

                // Grouped with tighter spacing: the trip link's tappable area is
                // 44pt tall, taller than its text, so it brings its own gap.
                VStack(spacing: compact ? 0 : 10) {
                    if battery.shouldSuggestLowPower && !viewModel.isLowPowerMode {
                        Button(action: { viewModel.isLowPowerMode = true }) {
                            Label(lowBatteryPrompt, systemImage: "battery.25")
                                .font(.footnote.bold())
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .foregroundColor(midnightIdle ? theme.onAccent : .black)
                                .background(midnightIdle ? theme.accent : .white)
                                .clipShape(Capsule())
                        }
                        .accessibilityHint("Turns on Low Power SOS")
                    } else {
                        Text(footnoteText)
                            .font(.footnote)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                            .foregroundColor(fgSecondary)
                            .padding(.horizontal)
                    }

                    tripLink
                }

                Spacer(minLength: 10)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .padding(.horizontal, 22)
            .background(screenBackground.edgesIgnoringSafeArea(.all))
            .onAppear {
                pulse = true
                handlePendingAction()
                FakeCallStore.shared.resume()
            }
        }
        // iOS suspends the app in the background, which freezes the pattern
        // and can leave the torch stuck on. Stop cleanly so the torch is off
        // and the UI matches reality when the user returns.
        .onChange(of: scenePhase) { phase in
            if phase == .background && viewModel.isSOSActive {
                endSignalRound()
                viewModel.stopSOS()
            }
            if phase == .active {
                reminders.refresh()
                handlePendingAction()
                // A fake call set before the app was closed, or one whose
                // screen couldn't open yet.
                FakeCallStore.shared.resume()
            }
        }
        .onChange(of: actionRouter.pendingAction) { _ in
            handlePendingAction()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
            handlePendingAction()
        }
        .alert(isPresented: $reminders.showPermissionAlert) {
            Alert(
                title: Text("Notifications Are Off"),
                message: Text("To get signal reminders, allow notifications for SOS Light in Settings."),
                primaryButton: .default(Text("Open Settings")) {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                },
                secondaryButton: .cancel(Text("Not Now"))
            )
        }
    }

    // MARK: Look
    // While SOS is broadcasting, the screen itself is the signal: it flashes
    // pure white/black in every look. Midnight styling applies only when idle.

    private var onWhite: Bool { viewModel.screenColor == .white }
    private var midnightIdle: Bool { theme.isModern && !viewModel.isSOSActive }
    private var fg: Color { onWhite ? .black : .white }
    private var fgSecondary: Color { midnightIdle ? theme.textSecondary : fg.opacity(0.72) }
    private var screenBackground: Color { viewModel.isSOSActive ? viewModel.screenColor : theme.background }

    private var dialFill: Color {
        if midnightIdle { return theme.accent }
        // Low Power while broadcasting: outlined button, so no large white
        // area keeps the display busy.
        if isDimmedButton { return .black }
        return onWhite ? .black : .white
    }

    private var dialText: Color {
        if midnightIdle { return theme.onAccent }
        if isDimmedButton { return .white }
        return onWhite ? .white : .black
    }

    private var emergencyNumber: String {
        _ = emergencyRegion // re-render when the country changes in Settings
        return EmergencyNumbers.primaryNumber
    }

    // "Leave a trip plan" when idle; trip status (or OVERDUE) while out.
    private var tripLink: some View {
        let overdue = trips.isOverdue
        let title: String = {
            guard let trip = trips.plan else { return "Going out? Leave a trip plan" }
            if trip.isQuick {
                if overdue { return theme.isModern ? "Check-in overdue · tap to check in" : "CHECK-IN OVERDUE · tap to check in" }
                return "Check-in running · by \(TripPlanStore.format(trip.returnBy))"
            }
            if overdue { return theme.isModern ? "Trip overdue · tap to check in" : "TRIP OVERDUE · tap to check in" }
            return "On a trip · back by \(TripPlanStore.format(trip.returnBy))"
        }()
        let highlight: Color = midnightIdle ? theme.accent : fg
        let onHighlight: Color = midnightIdle ? theme.onAccent : (onWhite ? .white : .black)
        return Button(action: { showTripPlan = true }) {
            HStack(spacing: 6) {
                Image(systemName: trips.plan == nil ? "figure.hiking" : (overdue ? "exclamationmark.triangle.fill" : "clock"))
                    .foregroundColor(overdue ? onHighlight : (midnightIdle ? theme.accent : fg.opacity(0.85)))
                Text(title)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Image(systemName: "chevron.right").font(.caption2.bold())
            }
            .font(midnightIdle ? .system(size: 14, weight: .semibold) : .system(size: 14, weight: .bold, design: .rounded))
            .padding(.horizontal, overdue ? 12 : 0)
            .padding(.vertical, overdue ? 6 : 0)
            .foregroundColor(overdue ? onHighlight : (midnightIdle ? theme.textPrimary : fg.opacity(0.85)))
            .background(overdue ? highlight : Color.clear)
            .clipShape(Capsule())
            // The link looks the same; the tappable area is a full 44pt.
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .sheet(isPresented: $showTripPlan) {
            TripPlanView(isPresented: $showTripPlan)
        }
    }

    private var isDimmedButton: Bool {
        viewModel.isLowPowerMode && viewModel.isSOSActive
    }

    // While broadcasting, the status line also shows how long SOS has been
    // running. It ticks on its own clock: in Low Power the screen doesn't
    // flash, so nothing else would redraw it.
    @ViewBuilder
    private var statusLabel: some View {
        if let startedAt = viewModel.startedAt {
            TimelineView(.periodic(from: startedAt, by: 1)) { context in
                statusText(elapsed: context.date.timeIntervalSince(startedAt))
            }
        } else {
            statusText(elapsed: nil)
        }
    }

    private func statusText(elapsed: TimeInterval?) -> some View {
        Text(statusLine(elapsed: elapsed))
            .font(midnightIdle
                  ? .subheadline.weight(.semibold)
                  : .system(size: 13, weight: .bold, design: .monospaced))
            .tracking(theme.isModern ? 0 : 1.2)
            .foregroundColor(fgSecondary)
    }

    private func statusLine(elapsed: TimeInterval?) -> String {
        var state = viewModel.isSOSActive ? "Broadcasting" : "Standby"
        if let elapsed { state += " " + Self.clock(elapsed) }
        guard let percent = battery.percentText else { return theme.label(state) }
        return theme.label("\(state) · Battery \(percent)")
    }

    // 0:42, 12:05, 1:02:33
    private static func clock(_ interval: TimeInterval) -> String {
        let seconds = max(0, Int(interval))
        let (h, m, s) = (seconds / 3600, (seconds % 3600) / 60, seconds % 60)
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%d:%02d", m, s)
    }

    private var lowBatteryPrompt: String {
        if let percent = battery.percentText, !battery.isSystemLowPowerMode {
            return "Battery \(percent). Tap for Low Power SOS"
        }
        return "Battery saver is on. Tap for Low Power SOS"
    }

    private var footnoteText: String {
        if isSignalRound {
            return "Signal round: SOS stops by itself after 1 minute. Then stay quiet and listen for a reply."
        }
        if roundJustEnded && !viewModel.isSOSActive {
            return "Round done. Stay quiet and listen for a reply. Lock your phone to save battery; the next reminder comes in \(SignalReminderService.intervalMinutes) minutes."
        }
        if reminders.isOn, let endsAt = reminders.endsAt {
            let time = DateFormatter.localizedString(from: endsAt, dateStyle: .none, timeStyle: .short)
            return "Reminders on: every \(SignalReminderService.intervalMinutes) min until \(time). Lock your phone between signals to save battery."
        }
        if viewModel.isLowPowerMode {
            return "Low Power: torch only, dim screen, longer pause between rounds. Point the torch toward where help may come from."
        }
        if viewModel.isSoundOn {
            return "Sound is ON: a loud tone plays with the light, even in silent mode. Turn your volume all the way up."
        }
        if viewModel.isSOSActive {
            return "Sending SOS with flash + screen. Tap Stop SOS to end it."
        }
        return "Tap once to send the SOS signal with flash + screen."
    }

    // Send location / Call: outlined capsules in Classic, filled cards in Midnight.
    private func actionButton(title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: systemImage)
                    .foregroundColor(midnightIdle ? theme.accent : fg)
                Text(title)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .font(midnightIdle ? .system(size: 15, weight: .bold) : .system(size: 15, weight: .bold, design: .rounded))
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .foregroundColor(fg)
            .background(midnightIdle ? theme.surface : Color.clear)
            .overlay(
                RoundedRectangle(cornerRadius: midnightIdle ? theme.cardRadius : 30, style: .continuous)
                    .stroke(midnightIdle ? Color.clear : fg, lineWidth: 1.5)
            )
            .clipShape(RoundedRectangle(cornerRadius: midnightIdle ? theme.cardRadius : 30, style: .continuous))
        }
    }

    private func modeToggle(title: String, systemImage: String, isOn: Bool, hint: String, action: @escaping () -> Void) -> some View {
        let onFill: Color = midnightIdle ? theme.accent : fg
        let onText: Color = midnightIdle ? theme.onAccent : (onWhite ? .white : .black)
        let offFill: Color = midnightIdle ? theme.elevated : Color.clear
        return Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(midnightIdle ? .system(size: 13, weight: .semibold) : .system(size: 13, weight: .bold, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .padding(.horizontal, 10)
                .padding(.vertical, 10)
                .foregroundColor(isOn ? onText : fg)
                .background(isOn ? onFill : offFill)
                .overlay(Capsule().stroke(midnightIdle ? Color.clear : fg.opacity(isOn ? 1 : 0.6), lineWidth: 1))
                .clipShape(Capsule())
                // The chip stays compact; the tappable area is a full 44pt.
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("\(title.capitalized) \(isOn ? "on" : "off")")
        .accessibilityHint(hint)
    }

    // Only act once the app is actually in the foreground: a shortcut or a
    // tapped reminder arrives while the app is still coming up from the
    // background, and SOS started then would be stopped by the background
    // handler above. UIKit's state is checked rather than the captured
    // scenePhase, which can be stale here; didBecomeActive retries.
    private func handlePendingAction() {
        guard UIApplication.shared.applicationState == .active, let action = actionRouter.consume() else { return }
        switch action {
        case .startSOS:
            endSignalRound()
            if !viewModel.isSOSActive { viewModel.startSOS() }
        case .stopSOS:
            endSignalRound()
            if viewModel.isSOSActive { viewModel.stopSOS() }
        case .sendLocation:
            showSendLocation = true
        case .signalRound:
            startSignalRound()
        case .tripPlan:
            showTripPlan = true
        case .alarm:
            LoudAlarm.shared.start()
        }
    }

    // One minute of SOS, then stop so the user can listen and save battery.
    // If SOS is already running (the user started it), leave it running.
    private func startSignalRound() {
        guard !viewModel.isSOSActive else { return }
        roundJustEnded = false
        viewModel.startSOS()
        isSignalRound = true
        signalRoundTask?.cancel()
        signalRoundTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: Self.signalRoundSeconds * 1_000_000_000)
            guard !Task.isCancelled, isSignalRound else { return }
            isSignalRound = false
            signalRoundTask = nil
            if viewModel.isSOSActive {
                viewModel.stopSOS()
                roundJustEnded = true
            }
        }
    }

    private func endSignalRound() {
        signalRoundTask?.cancel()
        signalRoundTask = nil
        isSignalRound = false
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        MainAppView()
    }
}



