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
    @State private var showAdsAndAppFunctionality = false
    @State private var pulse = false
    @State private var showSendLocation = false
    @State private var showEmergencyCall = false
    @State private var showGuide = false
    @State private var showTripPlan = false
    @ObservedObject private var trips = TripPlanStore.shared
    @State private var emergencyNumber = EmergencyNumbers.primaryNumber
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
                HStack {
                    Text("SOS LIGHT")
                        .font(.system(size: 32, weight: .black, design: .rounded))
                        .foregroundColor(viewModel.screenColor == .white ? .black : .white)
                        .tracking(2)
                    Spacer()
                    Button(action: { showGuide = true }) {
                        Image(systemName: "book")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundColor(viewModel.screenColor == .white ? .black : .white)
                            .padding(10)
                            .overlay(
                                Circle()
                                    .stroke(viewModel.screenColor == .white ? Color.black.opacity(0.5) : Color.white.opacity(0.45), lineWidth: 1)
                            )
                    }
                    .accessibilityLabel("Survival guide")
                    .accessibilityHint("Offline first aid and survival steps")
                    .sheet(isPresented: $showGuide) {
                        SurvivalGuideView(isPresented: $showGuide)
                    }
                    Button(action: {
                        showAdsAndAppFunctionality = true
                    }) {
                        Image(systemName: "questionmark.circle")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundColor(viewModel.screenColor == .white ? .black : .white)
                            .padding(10)
                            .overlay(
                                Circle()
                                    .stroke(viewModel.screenColor == .white ? Color.black.opacity(0.5) : Color.white.opacity(0.45), lineWidth: 1)
                            )
                    }
                }
                .padding(.top, geometry.safeAreaInsets.top + 8)

                VStack(spacing: 10) {
                    Text(statusLine)
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .tracking(1.2)
                        .foregroundColor(viewModel.screenColor == .white ? .black.opacity(0.8) : .white.opacity(0.8))

                    HStack(spacing: 10) {
                        Circle()
                            .fill(viewModel.screenColor == .white ? Color.black : Color.white)
                            .frame(width: 8, height: 8)
                            .opacity(viewModel.isSOSActive ? (pulse ? 0.25 : 1.0) : 0.35)

                        Text(viewModel.isSOSActive ? "SOS ACTIVE" : "SOS INACTIVE")
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundColor(viewModel.screenColor == .white ? .black : .white)
                    }

                    HStack(spacing: compact ? 6 : 8) {
                        modeToggle(
                            title: "SOUND",
                            systemImage: viewModel.isSoundOn ? "speaker.wave.3.fill" : "speaker.slash.fill",
                            isOn: viewModel.isSoundOn,
                            hint: "Plays a loud tone with the light signal, even in silent mode"
                        ) {
                            viewModel.isSoundOn.toggle()
                        }
                        modeToggle(
                            title: "LOW POWER",
                            systemImage: viewModel.isLowPowerMode ? "battery.25" : "battery.100",
                            isOn: viewModel.isLowPowerMode,
                            hint: "Torch only with a dim screen and longer pauses, so the signal lasts longer"
                        ) {
                            viewModel.isLowPowerMode.toggle()
                        }
                        modeToggle(
                            title: "REMIND",
                            systemImage: reminders.isOn ? "bell.fill" : "bell.slash",
                            isOn: reminders.isOn,
                            hint: "Notifies you every \(SignalReminderService.intervalMinutes) minutes that it's time to signal, so you can lock your phone in between"
                        ) {
                            reminders.setOn(!reminders.isOn)
                        }
                    }
                    .padding(.top, 4)
                    .fixedSize(horizontal: false, vertical: true)
                }

                ZStack {
                    Circle()
                        .stroke(viewModel.screenColor == .white ? Color.black.opacity(0.2) : Color.white.opacity(0.2), lineWidth: 1)
                        .frame(width: compact ? 188 : 240, height: compact ? 188 : 240)

                    Circle()
                        .stroke(viewModel.screenColor == .white ? Color.black.opacity(0.35) : Color.white.opacity(0.35), lineWidth: 2)
                        .frame(width: compact ? 166 : 210, height: compact ? 166 : 210)
                        .scaleEffect(viewModel.isSOSActive && pulse ? 1.08 : 1.0)
                        .opacity(viewModel.isSOSActive ? 1 : 0.5)
                        .animation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: pulse)

                    Button(action: {
                        endSignalRound()
                        roundJustEnded = false
                        viewModel.toggleSOS()
                    }) {
                        Text(viewModel.isSOSActive ? "STOP SOS" : "START SOS")
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .tracking(1)
                            .frame(width: compact ? 136 : 170, height: compact ? 136 : 170)
                            // Low Power while broadcasting: outlined button, so
                            // no large white area keeps the display busy.
                            .background(isDimmedButton ? Color.black : (viewModel.screenColor == .white ? Color.black : Color.white))
                            .foregroundColor(isDimmedButton ? .white : (viewModel.screenColor == .white ? .white : .black))
                            .clipShape(Circle())
                            .overlay(
                                Circle()
                                    .stroke(viewModel.screenColor == .white ? Color.black : Color.white, lineWidth: 2)
                            )
                    }
                    .shadow(color: (viewModel.screenColor == .white ? Color.black : Color.white).opacity(0.15), radius: 12, x: 0, y: 6)
                }

                HStack(spacing: 10) {
                    actionCapsule(title: "SEND LOCATION", systemImage: "location.fill") {
                        showSendLocation = true
                    }
                    .accessibilityHint("Opens a text message with your location for your emergency contacts")

                    actionCapsule(title: "CALL \(emergencyNumber)", systemImage: "phone.fill") {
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
                        .sheet(isPresented: $showEmergencyCall, onDismiss: {
                            emergencyNumber = EmergencyNumbers.primaryNumber
                        }) {
                            EmergencyCallView(isPresented: $showEmergencyCall)
                        }
                )

                if battery.shouldSuggestLowPower && !viewModel.isLowPowerMode {
                    Button(action: { viewModel.isLowPowerMode = true }) {
                        Label(lowBatteryPrompt, systemImage: "battery.25")
                            .font(.footnote.bold())
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .foregroundColor(.black)
                            .background(Color.white)
                            .clipShape(Capsule())
                    }
                    .accessibilityHint("Turns on Low Power SOS")
                } else {
                    Text(footnoteText)
                        .font(.footnote)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .foregroundColor(viewModel.screenColor == .white ? .black.opacity(0.7) : .white.opacity(0.7))
                        .padding(.horizontal)
                }
                
                tripLink

                Spacer(minLength: 10)
//                Text("❤️ Love SOS Light? Open SOS Relax to learn more")
//                    .font(.footnote)
//                    .multilineTextAlignment(.center)
//                    .padding(.horizontal)
//                    .padding()
                
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .padding(.horizontal, 22)
            .background(viewModel.screenColor.edgesIgnoringSafeArea(.all))
            .sheet(isPresented: $showAdsAndAppFunctionality) {
                ShowAdsAndAppFunctionalityView(isSoundOn: $viewModel.isSoundOn, onConfirm: {
                    showAdsAndAppFunctionality = false
                })
            }
            .onAppear {
                pulse = true
                handlePendingAction()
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

    // "Leave a trip plan" when idle; trip status (or OVERDUE) while out.
    private var tripLink: some View {
        let onWhite = viewModel.screenColor == .white
        let foreground: Color = onWhite ? .black : .white
        let overdue = trips.isOverdue
        let title: String = {
            guard let trip = trips.plan else { return "Going out? Leave a trip plan" }
            if overdue { return "TRIP OVERDUE · tap to check in" }
            return "On a trip · back by \(TripPlanStore.format(trip.returnBy))"
        }()
        return Button(action: { showTripPlan = true }) {
            HStack(spacing: 6) {
                Image(systemName: trips.plan == nil ? "figure.hiking" : (overdue ? "exclamationmark.triangle.fill" : "clock"))
                Text(title)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Image(systemName: "chevron.right").font(.caption2.bold())
            }
            .font(.system(size: 14, weight: .bold, design: .rounded))
            .padding(.horizontal, overdue ? 12 : 0)
            .padding(.vertical, overdue ? 6 : 0)
            .foregroundColor(overdue ? (onWhite ? .white : .black) : foreground.opacity(0.85))
            .background(overdue ? foreground : Color.clear)
            .clipShape(Capsule())
        }
        .sheet(isPresented: $showTripPlan) {
            TripPlanView(isPresented: $showTripPlan)
        }
    }

    private var isDimmedButton: Bool {
        viewModel.isLowPowerMode && viewModel.isSOSActive
    }

    private var statusLine: String {
        let state = viewModel.isSOSActive ? "BROADCASTING" : "STANDBY"
        guard let percent = battery.percentText else { return state }
        return "\(state) · BATTERY \(percent)"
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
        return "Tap once to send the SOS signal with flash + screen."
    }

    private func actionCapsule(title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        let foreground: Color = viewModel.screenColor == .white ? .black : .white
        return Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .padding(.horizontal, 10)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .foregroundColor(foreground)
                .overlay(Capsule().stroke(foreground, lineWidth: 1.5))
        }
    }

    private func modeToggle(title: String, systemImage: String, isOn: Bool, hint: String, action: @escaping () -> Void) -> some View {
        let onWhite = viewModel.screenColor == .white
        let foreground: Color = onWhite ? .black : .white
        return Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .foregroundColor(isOn ? (onWhite ? .white : .black) : foreground)
                .background(isOn ? foreground : Color.clear)
                .overlay(Capsule().stroke(foreground.opacity(isOn ? 1 : 0.6), lineWidth: 1))
                .clipShape(Capsule())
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



