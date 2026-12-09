//
//  ContentView.swift
//  SOS Light
//
//  Created by Pieter Yoshua Natanael on 11/06/24.
//
//SOS Light is designed to maximize the chances of getting help in emergency situations, both indoors and outdoors, for users of all ages. With a simple tap, the app activates your screen and camera flash to blink a Morse code: SOS
//link Apple store :https://apps.apple.com/app/s0s-light/id6504213303
//
//  The SOS tab is drawn like a small device: icon-only controls in recessed
//  pockets and one big SOS button (see TactileControls.swift). The "?" button
//  puts a short label under every control; labels show on first launch and
//  stay hidden once the person turns them off.

import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = SOSViewModel()
    @StateObject private var battery = BatteryMonitor()
    @State private var pulse = false
    @State private var showSendLocation = false
    @State private var showEmergencyCall = false
    @State private var showGuide = false
    @State private var showTripPlan = false
    @State private var showSettings = false
    @State private var showHelp = false
    // While SOS broadcasts, the controls fade away after a few seconds so
    // the whole screen is the signal. Any tap brings them back.
    @State private var controlsHidden = false
    @State private var hideTask: Task<Void, Never>?
    private static let hideControlsAfter: UInt64 = 8
    // Off by default: the icons stand alone, and "?" shows the labels and
    // the "How each button works" link.
    // "?" pages through what each button does on the screen; nil = off.
    @State private var explainPage: Int?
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
    // A short note on the screen after a button is pressed.
    @State private var screenNote: String?
    @State private var screenNoteTask: Task<Void, Never>?
    @State private var awaitingReminderNote = false
    private static let signalRoundSeconds: UInt64 = 60
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        GeometryReader { geometry in
            // Short screens (iPhone SE, ~600pt usable) get tighter spacing and
            // a smaller SOS button; narrow ones (320pt) smaller caps.
            let size = Sizes(compact: geometry.size.height < 640, narrow: geometry.size.width < 350)
            VStack(spacing: size.compact ? 8 : 18) {
                header(size)
                    // The GeometryReader already sits inside the safe area, so
                    // this is only the gap below the status bar.
                    .padding(.top, size.compact ? 4 : 16)

                // With the spacer at the bottom, this centres the controls in
                // whatever room a tall screen has left.
                Spacer(minLength: 0)

                displayScreen(size)
                controlsRow(size)
                sosButton(size)
                keysRow(size)

                Spacer(minLength: 8)
            }
            .frame(maxWidth: 440)
            .padding(.horizontal, size.narrow ? 14 : 20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .opacity(controlsHidden ? 0 : 1)
            .allowsHitTesting(!controlsHidden)
            .accessibilityHidden(controlsHidden)
            // Any tap on the controls restarts the countdown.
            .simultaneousGesture(TapGesture().onEnded { scheduleHideControls() })
            .background(palette.body.edgesIgnoringSafeArea(.all))
            .overlay(revealCatcher)
            .onAppear {
                pulse = true
                viewModel.refreshTorch()
                handlePendingAction()
                FakeCallStore.shared.resume()
            }
        }
        // iOS suspends the app in the background, which freezes the pattern
        // and can leave the torch stuck on. Stop cleanly so the torch is off
        // and the UI matches reality when the user returns. A plain torch
        // stays on, like a normal flashlight.
        .hidesTabBarAndOverlays(controlsHidden)
        .statusBar(hidden: controlsHidden)
        .onChange(of: viewModel.isSOSActive) { active in
            TabBarStyle.setBroadcasting(active)
            if active {
                explainPage = nil
                scheduleHideControls()
            } else {
                showControls()
            }
        }
        .onChange(of: scenePhase) { phase in
            if phase == .background && viewModel.isSOSActive {
                endSignalRound()
                viewModel.stopSOS()
            }
            if phase == .active {
                viewModel.refreshTorch()
                reminders.refresh()
                handlePendingAction()
                // A fake call set before the app was closed, or one whose
                // screen couldn't open yet.
                FakeCallStore.shared.resume()
            }
        }
        .onChange(of: reminders.isOn) { on in
            // Only after the user pressed the bell (permission can take a moment).
            guard awaitingReminderNote else { return }
            awaitingReminderNote = false
            showOnScreen(on
                ? "Reminders on. Every \(SignalReminderService.intervalMinutes) min for 3 hours it's time to signal. Lock your phone in between."
                : "Reminders off.")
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

    // MARK: Flash-only screen

    /// While the controls are hidden, a tap anywhere only brings them back,
    /// so it can't press a button the person couldn't see.
    @ViewBuilder
    private var revealCatcher: some View {
        if controlsHidden {
            Color.clear
                .contentShape(Rectangle())
                .edgesIgnoringSafeArea(.all)
                .onTapGesture { showControls(); scheduleHideControls() }
                .accessibilityElement()
                .accessibilityLabel("SOS is flashing")
                .accessibilityHint("Shows the controls")
                .accessibilityAddTraits(.isButton)
        }
    }

    private var sheetShown: Bool {
        showSendLocation || showEmergencyCall || showGuide || showTripPlan || showSettings || showHelp
    }

    /// Hide the controls once SOS has run untouched for a few seconds.
    /// Not with VoiceOver, which needs the controls to stay findable.
    private func scheduleHideControls() {
        hideTask?.cancel()
        guard viewModel.isSOSActive, !UIAccessibility.isVoiceOverRunning else { return }
        hideTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: Self.hideControlsAfter * 1_000_000_000)
            guard !Task.isCancelled, viewModel.isSOSActive else { return }
            // Never hide behind an open sheet; try again later.
            if sheetShown {
                scheduleHideControls()
                return
            }
            withAnimation(.easeInOut(duration: 0.6)) { controlsHidden = true }
        }
    }

    private func showControls() {
        hideTask?.cancel()
        hideTask = nil
        withAnimation(.easeInOut(duration: 0.25)) { controlsHidden = false }
    }

    // MARK: Sizes

    private struct Sizes {
        let compact: Bool
        let narrow: Bool
        var cap: CGFloat { narrow ? 42 : (compact ? 46 : 52) }
        var capSpacing: CGFloat { narrow ? 6 : (compact ? 8 : 12) }
        var label: CGFloat { cap + (narrow ? 8 : 12) }
        var switchWidth: CGFloat { narrow ? 62 : 72 }
        var switchHeight: CGFloat { narrow ? 38 : 42 }
        var dial: CGFloat { compact ? 136 : 168 }
        var key: CGFloat { compact ? 48 : 54 }
        var outerRing: CGFloat { dial + (compact ? 52 : 70) }
        var innerRing: CGFloat { dial + (compact ? 30 : 40) }
    }

    // MARK: Header

    private func header(_ size: Sizes) -> some View {
        HStack(alignment: .top, spacing: size.capSpacing) {
            Text(theme.label("SOS Light"))
                .font(theme.titleFont(theme.isModern ? 28 : 30))
                .tracking(theme.isModern ? 0 : 2)
                .foregroundColor(palette.glyph)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(height: 44)
            Spacer(minLength: 4)

            control {
                capButton("book.fill", size: 44) { showGuide = true }
            }
            .accessibilityLabel("Survival guide")
            .accessibilityHint("Offline survival steps")
            .sheet(isPresented: $showGuide) {
                SurvivalGuideView(isPresented: $showGuide)
            }

            control {
                capButton("questionmark", size: 44, isOn: explainPage != nil) {
                    explainPage = explainPage == nil ? 0 : nil
                }
            }
            .accessibilityLabel(explainPage == nil ? "Explain the buttons" : "Stop explaining")
            .accessibilityHint("The screen shows what each button does")
            .sheet(isPresented: $showHelp) {
                NavigationView {
                    HelpPageView(title: "How SOS Light works", items: HelpContent.sos)
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Done") { showHelp = false }
                            }
                        }
                }
                .navigationViewStyle(.stack)
            }

            control {
                capButton("gearshape.fill", size: 44) { openSettings() }
            }
            .accessibilityLabel("Settings")
            .sheet(isPresented: $showSettings) {
                SettingsView(isPresented: $showSettings)
            }
        }
    }

    // MARK: Screen

    /// A black display set into the panel. Status on top; below it whatever
    /// needs saying right now (what a button just did, battery, signal
    /// round, trip), so no text floats around the controls.
    /// While SOS broadcasts it turns into a plain outline, so the flashing
    /// screen stays one clean colour.
    private func displayScreen(_ size: Sizes) -> some View {
        let glass = RoundedRectangle(cornerRadius: 12, style: .continuous)
        let message = screenMessage
        return VStack(alignment: .leading, spacing: size.compact ? 5 : 7) {
            HStack(spacing: 8) {
                // Status light: lit while broadcasting, dim on standby.
                Circle()
                    .fill(viewModel.isSOSActive ? displayInk : displayInk.opacity(0.3))
                    .frame(width: 8, height: 8)
                statusLabel
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)

            Rectangle()
                .fill(displayInk.opacity(0.14))
                .frame(height: 1)
                .accessibilityHidden(true)

            screenLine(message)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .id(message.text) // fade between messages
                .transition(.opacity)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, size.compact ? 8 : 11)
        .frame(height: size.compact ? 88 : 108)
        .background(glass.fill(displayGlass))
        .overlay(glass.strokeBorder(viewModel.isSOSActive ? palette.wellStroke : Color.white.opacity(0.06), lineWidth: 1))
        .padding(viewModel.isSOSActive ? 0 : 5)
        .tactileWell(palette, radius: 16)
        .animation(.easeInOut(duration: 0.25), value: message.text)
    }

    @ViewBuilder
    private func screenLine(_ message: ScreenMessage) -> some View {
        let line = HStack(alignment: .firstTextBaseline, spacing: 6) {
            if let symbol = message.symbol {
                Image(systemName: symbol)
            }
            Text(message.text)
                .multilineTextAlignment(.leading)
                .lineLimit(message.footer == nil ? 3 : 2)
                .minimumScaleFactor(0.85)
                .fixedSize(horizontal: false, vertical: true)
            if message.action != nil && message.footer == nil {
                Image(systemName: "chevron.right").font(.caption2.bold())
            }
        }
        .font(.system(size: 14, weight: message.urgent ? .bold : .semibold, design: .rounded))
        .foregroundColor(message.dim ? displayInk.opacity(0.55) : displayInk)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .overlay(alignment: .bottomTrailing) {
            if let footer = message.footer {
                Text(footer)
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundColor(displayInk.opacity(0.5))
                    .accessibilityHidden(true)
            }
        }

        if let action = message.action {
            Button(action: action) {
                line.contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(message.hint ?? "")
        } else {
            line
        }
    }

    private struct ScreenMessage {
        var text: String
        var symbol: String? = nil
        var urgent = false
        var dim = false
        var action: (() -> Void)? = nil
        var hint: String? = nil
        var footer: String? = nil
    }

    /// What each button on this screen does, one per page.
    private static let explanations: [(symbol: String, text: String)] = [
        ("light.max", "SOS flashes SOS in Morse code with the torch and screen. Tap it again to stop."),
        ("speaker.wave.3.fill", "Sound adds a loud tone to the light. It plays even in silent mode."),
        ("battery.25", "Low power: torch only, a dim screen and longer pauses, so the signal lasts longer."),
        ("bell.fill", "Reminders tell you every \(SignalReminderService.intervalMinutes) min, for 3 hours, that it's time to signal."),
        ("flashlight.on.fill", "The switch turns the torch on as a plain, steady light."),
        ("location.fill", "Send location texts your position and battery to your emergency contacts."),
        ("phone.fill", "The phone key shows your local emergency numbers to call."),
        ("figure.hiking", "Trip plan tells someone where you're going and when you'll be back."),
        ("book.fill", "The book opens the offline survival guide."),
        ("gearshape.fill", "Settings: your country, contacts, looks and more tools."),
    ]

    private func explanation(_ page: Int) -> ScreenMessage {
        let count = Self.explanations.count
        if page >= count {
            return ScreenMessage(text: "Everything SOS Light does, in more detail", symbol: "questionmark.circle",
                                 action: { showHelp = true },
                                 footer: "Tap ? to close")
        }
        let item = Self.explanations[page]
        return ScreenMessage(text: item.text, symbol: item.symbol,
                             action: { explainPage = page + 1 },
                             hint: "Shows the next button",
                             footer: "\(page + 1) of \(count) · tap for next")
    }

    /// The one thing the screen says now, most pressing first.
    private var screenMessage: ScreenMessage {
        if let note = screenNote {
            return ScreenMessage(text: note)
        }
        if let page = explainPage, !viewModel.isSOSActive {
            return explanation(page)
        }
        if battery.shouldSuggestLowPower && !viewModel.isLowPowerMode {
            return ScreenMessage(text: lowBatteryPrompt, symbol: "battery.25", urgent: true,
                                 action: {
                                     viewModel.isLowPowerMode = true
                                     showOnScreen("Low power on. Torch only, dim screen and longer pauses, so the battery lasts.")
                                 },
                                 hint: "Turns on Low Power SOS")
        }
        if let trip = trips.plan, trips.isOverdue {
            let title = trip.isQuick ? "Check-in overdue" : "Trip overdue"
            return ScreenMessage(text: theme.label(title) + ". Tap to check in.",
                                 symbol: "exclamationmark.triangle.fill", urgent: true,
                                 action: { showTripPlan = true })
        }
        if isSignalRound {
            return ScreenMessage(text: "Signal round: SOS stops by itself after 1 minute. Then stay quiet and listen for a reply.")
        }
        if roundJustEnded && !viewModel.isSOSActive {
            return ScreenMessage(text: "Round done. Stay quiet and listen for a reply. Lock your phone to save battery; next reminder in \(SignalReminderService.intervalMinutes) min.")
        }
        if viewModel.isSOSActive {
            return ScreenMessage(text: "Flashing SOS: ··· ––– ···. Tap Stop when help can see you.")
        }
        if let trip = trips.plan {
            let text = trip.isQuick
                ? "Check-in running. Message them by \(TripPlanStore.format(trip.returnBy))."
                : "On a trip. Back by \(TripPlanStore.format(trip.returnBy))."
            return ScreenMessage(text: text, symbol: "clock", action: { showTripPlan = true })
        }
        return ScreenMessage(text: "Ready. Press SOS to flash for help.", dim: true)
    }

    /// Shows what a button just did for a few seconds.
    private func showOnScreen(_ text: String) {
        screenNoteTask?.cancel()
        screenNote = text
        screenNoteTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 4_000_000_000)
            guard !Task.isCancelled else { return }
            screenNote = nil
        }
    }

    /// Text on the screen: the look's accent, like a lit display. While
    /// broadcasting, the flat signal colour.
    private var displayInk: Color {
        viewModel.isSOSActive ? palette.glyph : (theme.isModern ? theme.accent : .white)
    }

    private var displayGlass: Color {
        viewModel.isSOSActive ? .clear : Color(white: 0.03)
    }

    // MARK: Modes + torch

    private func controlsRow(_ size: Sizes) -> some View {
        HStack(alignment: .top, spacing: 10) {
            HStack(alignment: .top, spacing: size.capSpacing) {
                control {
                    capButton(viewModel.isSoundOn ? "speaker.wave.3.fill" : "speaker.slash.fill",
                              size: size.cap, isOn: viewModel.isSoundOn) {
                        viewModel.isSoundOn.toggle()
                        showOnScreen(viewModel.isSoundOn
                                     ? "Loud tone on. It plays with the light, even in silent mode."
                                     : "Loud tone off. Light only.")
                    }
                }
                .accessibilityLabel("Sound \(viewModel.isSoundOn ? "on" : "off")")
                .accessibilityHint("Plays a loud tone with the light signal, even in silent mode")

                control {
                    capButton(viewModel.isLowPowerMode ? "battery.25" : "battery.100",
                              size: size.cap, isOn: viewModel.isLowPowerMode) {
                        viewModel.isLowPowerMode.toggle()
                        showOnScreen(viewModel.isLowPowerMode
                                     ? "Low power on. Torch only, dim screen and longer pauses, so the battery lasts."
                                     : "Low power off. Torch and screen flash together.")
                    }
                }
                .accessibilityLabel("Low power \(viewModel.isLowPowerMode ? "on" : "off")")
                .accessibilityHint("Torch only with a dim screen and longer pauses, so the signal lasts longer")

                control {
                    capButton(reminders.isOn ? "bell.fill" : "bell.slash",
                              size: size.cap, isOn: reminders.isOn) {
                        awaitingReminderNote = true
                        reminders.setOn(!reminders.isOn)
                    }
                }
                .accessibilityLabel("Remind \(reminders.isOn ? "on" : "off")")
                .accessibilityHint("Notifies you every \(SignalReminderService.intervalMinutes) minutes that it's time to signal, so you can lock your phone in between")
            }
            .padding(10)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .tactileWell(palette)

            control {
                TactileSwitch(isOn: viewModel.isTorchOn, symbol: "flashlight.on.fill", palette: palette,
                              width: size.switchWidth, height: size.switchHeight) {
                    viewModel.setTorch(on: !viewModel.isTorchOn)
                    showOnScreen(viewModel.isTorchOn ? "Torch on. A steady light." : "Torch off.")
                }
                // Same height as a cap, so the rows line up.
                .frame(height: size.cap + palette.depth)
                .opacity(torchAvailable ? 1 : 0.4)
                .disabled(!torchAvailable)
            }
            .padding(10)
            .frame(maxHeight: .infinity)
            .tactileWell(palette)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Torch")
            .accessibilityValue(viewModel.isTorchOn ? "On" : "Off")
            .accessibilityHint(torchAvailable ? "Turns the torch on as a steady light" : torchLabel)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction {
                if torchAvailable { viewModel.setTorch(on: !viewModel.isTorchOn) }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var torchAvailable: Bool { viewModel.hasTorch && !viewModel.isSOSActive }

    private var torchLabel: String {
        if !viewModel.hasTorch { return "No torch" }
        if viewModel.isSOSActive { return "Torch in use by SOS" }
        return viewModel.isTorchOn ? "Torch on" : "Torch off"
    }

    // MARK: SOS button

    private func sosButton(_ size: Sizes) -> some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .stroke(palette.glyph.opacity(0.18), lineWidth: 1)
                    .frame(width: size.outerRing, height: size.outerRing)

                Circle()
                    .stroke(palette.glyph.opacity(0.35), lineWidth: 2)
                    .frame(width: size.innerRing, height: size.innerRing)
                    .scaleEffect(viewModel.isSOSActive && pulse ? 1.08 : 1.0)
                    .opacity(viewModel.isSOSActive ? 1 : 0.5)
                    .animation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: pulse)

                Button(action: {
                    endSignalRound()
                    roundJustEnded = false
                    viewModel.toggleSOS()
                }) {
                    Text(theme.label(viewModel.isSOSActive ? "Stop" : "SOS"))
                        .font(.system(size: viewModel.isSOSActive ? size.dial * 0.2 : size.dial * 0.26,
                                      weight: .heavy, design: .rounded))
                        .tracking(2)
                }
                .buttonStyle(palette.mainStyle(dimmed: isDimmedButton))
                .frame(width: size.dial, height: size.dial)
                .padding(.bottom, palette.depth)
                .accessibilityLabel(viewModel.isSOSActive ? "Stop SOS" : "Start SOS")
                .accessibilityHint("Flashes SOS in Morse code with the torch and screen")
            }
            .frame(height: size.outerRing)
        }
    }

    // MARK: Location, call, trip

    private func keysRow(_ size: Sizes) -> some View {
        let overdue = trips.isOverdue
        return HStack(alignment: .top, spacing: 10) {
            control {
                keyButton("location.fill", height: size.key) { showSendLocation = true }
            }
            .accessibilityLabel("Send location")
            .accessibilityHint("Opens a text message with your location for your emergency contacts")
            .sheet(isPresented: $showSendLocation) {
                SendLocationView(isPresented: $showSendLocation)
            }

            control {
                keyButton("phone.fill", text: emergencyNumber, height: size.key) { showEmergencyCall = true }
            }
            .accessibilityLabel("Call emergency services, \(emergencyNumber)")
            .accessibilityHint("Shows your local emergency numbers")
            .sheet(isPresented: $showEmergencyCall) {
                EmergencyCallView(isPresented: $showEmergencyCall)
            }

            control {
                keyButton(trips.plan == nil ? "figure.hiking" : (overdue ? "exclamationmark.triangle.fill" : "clock"),
                          height: size.key, isOn: overdue) { showTripPlan = true }
                    .frame(width: size.key)
            }
            .accessibilityLabel(overdue ? "Trip overdue, check in" : "Trip plan")
            .sheet(isPresented: $showTripPlan) {
                TripPlanView(isPresented: $showTripPlan)
            }
        }
    }

    // MARK: Building blocks

    /// One VoiceOver element: the control, with the label/hint set by the caller.
    private func control<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        content().accessibilityElement(children: .combine)
    }

    private func capButton(_ systemImage: String, size: CGFloat, isOn: Bool = false,
                           action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: size * 0.38, weight: .bold))
        }
        .buttonStyle(palette.capStyle(isOn: isOn))
        .frame(width: size, height: size)
        .padding(.bottom, palette.depth)
    }

    private func keyButton(_ systemImage: String, text: String? = nil, height: CGFloat, isOn: Bool = false,
                           action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: systemImage)
                if let text {
                    Text(text).lineLimit(1).minimumScaleFactor(0.7)
                }
            }
            .font(.system(size: 20, weight: .bold, design: .rounded))
            .padding(.horizontal, 8)
        }
        .buttonStyle(palette.keyStyle(isOn: isOn))
        .frame(height: height)
        .frame(maxWidth: .infinity)
        .padding(.bottom, palette.depth)
    }

    // If iOS refused to present (e.g. tapped while another sheet was still
    // closing), `showSettings` can be stuck at true with nothing on screen.
    // Reset it so the next tap always opens Settings.
    private func openSettings() {
        if showSettings {
            showSettings = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { showSettings = true }
        } else {
            showSettings = true
        }
    }

    // MARK: Look
    // While SOS is broadcasting, the screen itself is the signal: it flashes
    // pure white/black in every look, with flat outlined controls. The
    // tactile, coloured look applies only when idle.

    private var palette: TactilePalette {
        viewModel.isSOSActive
            ? .broadcasting(onWhite: viewModel.screenColor == .white)
            : .idle(theme)
    }

    private var emergencyNumber: String {
        _ = emergencyRegion // re-render when the country changes in Settings
        return EmergencyNumbers.primaryNumber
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
            .font(.system(size: 13, weight: .bold, design: .monospaced))
            .tracking(theme.isModern ? 0 : 1.2)
            .foregroundColor(displayInk.opacity(0.75))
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

private extension View {
    /// Hides the tab bar and the home indicator on iOS 16 and later, so the
    /// flashing fills the whole screen. On iOS 15 the tab bar stays.
    @ViewBuilder
    func hidesTabBarAndOverlays(_ hidden: Bool) -> some View {
        if #available(iOS 16.0, *) {
            self
                .toolbar(hidden ? .hidden : .visible, for: .tabBar)
                .persistentSystemOverlays(hidden ? .hidden : .automatic)
        } else {
            self
        }
    }
}
