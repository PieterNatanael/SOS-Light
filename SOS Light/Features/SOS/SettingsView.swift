//
//  SettingsView.swift
//  SOS Light
//
//  One Settings screen for the whole app. Every tab's gear button opens
//  this same view, and everything in it is stored once (UserDefaults or the
//  shared stores), so a change made here — or on the SOS screen — shows up
//  everywhere.
//
//  Replaces the old per-tab "?" sheets; their help text lives in Help.
//

import SwiftUI

enum SettingsSection: String {
    case look, sos, safety, help
}

struct SettingsView: View {
    @Binding var isPresented: Bool
    var scrollTo: SettingsSection?

    @CurrentTheme private var theme
    @AppStorage(AppLook.storageKey) private var look: AppLook = .classic
    @AppStorage(SOSViewModel.soundDefaultsKey) private var soundOn = false
    @AppStorage(SOSViewModel.lowPowerDefaultsKey) private var lowPower = false
    @ObservedObject private var reminders = SignalReminderService.shared
    @ObservedObject private var contacts = EmergencyContactsStore.shared
    @ObservedObject private var trips = TripPlanStore.shared

    @State private var region: String? = EmergencyNumbers.currentRegion
    @State private var showCountries = false
    @State private var showMedical = false
    @State private var showTrip = false
    @State private var showGuide = false
    @State private var showSupport = false

    var body: some View {
        NavigationView {
            ZStack {
                theme.backgroundView

                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 26) {
                            lookSection.id(SettingsSection.look)
                            sosSection.id(SettingsSection.sos)
                            safetySection.id(SettingsSection.safety)
                            helpSection.id(SettingsSection.help)
                            supportSection
                            Text("SOS Light \(appVersion) · Everything stays on this iPhone.")
                                .font(.footnote)
                                .foregroundColor(theme.textSecondary)
                                .frame(maxWidth: .infinity)
                                .padding(.bottom, 8)
                        }
                        .padding()
                    }
                    .onAppear {
                        if let scrollTo {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                                withAnimation { proxy.scrollTo(scrollTo, anchor: .top) }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { isPresented = false }
                        .foregroundColor(theme.accent)
                }
            }
        }
        .navigationViewStyle(.stack)
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showCountries) {
            CountryPickerView(selection: $region, isPresented: $showCountries)
        }
        .sheet(isPresented: $showTrip) { TripPlanView(isPresented: $showTrip) }
        .background(EmptyView().sheet(isPresented: $showGuide) { SurvivalGuideView(isPresented: $showGuide) })
        .background(EmptyView().sheet(isPresented: $showSupport) { SOSRelaxSubscriptionView(isPresented: $showSupport) })
        .fullScreenCover(isPresented: $showMedical) { ResponderCardView(isPresented: $showMedical) }
        .onChange(of: region) { EmergencyNumbers.currentRegion = $0 }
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

    private var lookSection: some View {
        section("Look") {
            HStack(spacing: 12) {
                ForEach(AppLook.allCases) { option in
                    Button(action: { withAnimation(.easeInOut(duration: 0.25)) { look = option } }) {
                        VStack(alignment: .leading, spacing: 10) {
                            LookPreview(look: option)
                            Text(option.name).font(.headline).foregroundColor(theme.textPrimary)
                            Text(option.subtitle)
                                .font(.caption)
                                .foregroundColor(theme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(theme.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: theme.cardRadius)
                                .stroke(look == option ? theme.accent : theme.border, lineWidth: look == option ? 2 : 1)
                        )
                        .cornerRadius(theme.cardRadius)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(option.name) look")
                    .accessibilityAddTraits(look == option ? .isSelected : [])
                }
            }
        }
    }

    // MARK: SOS

    private var sosSection: some View {
        section("SOS") {
            group {
                toggleRow("speaker.wave.3.fill", "Sound", "Loud tone with the light, even in silent mode", isOn: $soundOn)
                divider
                toggleRow("battery.25", "Low power", "Torch only, dim screen, longer pauses", isOn: $lowPower)
                divider
                toggleRow("bell.fill", "Signal reminders", "Every \(SignalReminderService.intervalMinutes) min for 3 hours", isOn: Binding(
                    get: { reminders.isOn },
                    set: { reminders.setOn($0) }
                ))
            }
        }
    }

    // MARK: Safety

    private var safetySection: some View {
        section("Safety") {
            group {
                NavigationLink(destination: EmergencyContactsSettingsView()) {
                    rowContent("person.2.fill", "Emergency contacts",
                               detail: contacts.contacts.isEmpty ? "None" : "\(contacts.contacts.count)")
                }
                divider
                Button(action: { showMedical = true }) {
                    rowContent("staroflife.fill", "Medical info", detail: ResponderInfoStore.shared.info.isEmpty ? "Not set" : nil)
                }
                divider
                Button(action: { showCountries = true }) {
                    rowContent("phone.fill", "Emergency numbers",
                               detail: region.map(EmergencyNumbers.countryName) ?? "Other country")
                }
                divider
                Button(action: { showTrip = true }) {
                    rowContent("figure.hiking", "Trip plan", detail: trips.plan == nil ? nil : (trips.isOverdue ? "Overdue" : "Active"))
                }
            }
        }
    }

    // MARK: Help

    private var helpSection: some View {
        section("Help") {
            group {
                NavigationLink(destination: HelpPageView(title: "How SOS Light works", items: HelpContent.sos)) {
                    rowContent("light.max", "How SOS Light works")
                }
                divider
                NavigationLink(destination: HelpPageView(title: "Diary", items: HelpContent.diary)) {
                    rowContent("square.and.pencil", "Using the diary")
                }
                divider
                Button(action: { showGuide = true }) {
                    rowContent("book.fill", "Survival & first aid guide")
                }
            }
        }
    }

    // MARK: Support

    private var supportSection: some View {
        section("Support") {
            group {
                Button(action: { showSupport = true }) {
                    rowContent("heart.fill", "Support SOS Light")
                }
            }
            Text(theme.label("Also from us"))
                .font(.caption.bold())
                .foregroundColor(theme.textSecondary)
                .padding(.top, 6)
            group {
                ForEach(Array(HelpContent.otherApps.enumerated()), id: \.offset) { index, app in
                    if index > 0 { divider }
                    Button(action: {
                        if let url = URL(string: app.url) { UIApplication.shared.open(url) }
                    }) {
                        rowContent(app.icon, app.name, external: true)
                    }
                }
            }
        }
    }

    // MARK: Building blocks

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(theme.label(title))
                .font(theme.isMidnight ? .title3.bold() : .caption.bold())
                .tracking(theme.isMidnight ? 0 : 1)
                .foregroundColor(theme.isMidnight ? theme.textPrimary : theme.textSecondary)
            content()
        }
    }

    private func group<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 0) { content() }
            .background(theme.surface)
            .overlay(RoundedRectangle(cornerRadius: theme.cardRadius).stroke(theme.border, lineWidth: 1))
            .cornerRadius(theme.cardRadius)
    }

    private var divider: some View {
        Rectangle()
            .fill(theme.isMidnight ? theme.elevated : Color.white.opacity(0.12))
            .frame(height: 1)
            .padding(.leading, 52)
    }

    private func rowContent(_ icon: String, _ title: String, detail: String? = nil, external: Bool = false) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(theme.accent)
                .frame(width: 24)
            Text(title)
                .font(.body)
                .foregroundColor(theme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .layoutPriority(1)
            Spacer(minLength: 8)
            if let detail {
                Text(detail)
                    .font(.subheadline)
                    .foregroundColor(theme.textSecondary)
                    .lineLimit(1)
            }
            Image(systemName: external ? "arrow.up.right" : "chevron.right")
                .font(.footnote.bold())
                .foregroundColor(theme.textSecondary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
        .contentShape(Rectangle())
    }

    private func toggleRow(_ icon: String, _ title: String, _ subtitle: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(theme.accent)
                    .frame(width: 24)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.body).foregroundColor(theme.textPrimary)
                    Text(subtitle).font(.caption).foregroundColor(theme.textSecondary)
                }
            }
        }
        .toggleStyle(SwitchToggleStyle(tint: theme.isMidnight ? theme.accent : .green))
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
    }
}

// MARK: - Look preview

// Tiny drawing of the SOS screen in each look, for the picker.
private struct LookPreview: View {
    let look: AppLook

    var body: some View {
        let t = Theme(look: look)
        return VStack(spacing: 6) {
            HStack(spacing: 3) {
                ForEach(0..<3) { index in
                    Capsule()
                        .fill(t.isMidnight ? (index == 1 ? t.accent : t.elevated) : Color.clear)
                        .overlay(Capsule().stroke(t.isMidnight ? Color.clear : Color.white.opacity(0.7), lineWidth: 1))
                        .frame(width: 18, height: 7)
                }
            }
            Circle()
                .fill(t.accent)
                .frame(width: 34, height: 34)
            HStack(spacing: 4) {
                RoundedRectangle(cornerRadius: t.isMidnight ? 3 : 5)
                    .fill(t.isMidnight ? t.surface : Color.clear)
                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(t.isMidnight ? Color.clear : Color.white, lineWidth: 1))
                RoundedRectangle(cornerRadius: t.isMidnight ? 3 : 5)
                    .fill(t.isMidnight ? t.surface : Color.clear)
                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(t.isMidnight ? Color.clear : Color.white, lineWidth: 1))
            }
            .frame(height: 12)
        }
        .padding(10)
        .frame(maxWidth: .infinity)
        .background(t.background)
        .cornerRadius(8)
        .accessibilityHidden(true)
    }
}

// MARK: - Emergency contacts

struct EmergencyContactsSettingsView: View {
    @CurrentTheme private var theme
    @ObservedObject private var store = EmergencyContactsStore.shared
    @StateObject private var presenter = SendLocationPresenter()

    var body: some View {
        ZStack {
            theme.backgroundView
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("The people Send My Location texts, and who appear on your medical card. Saved only on this iPhone.")
                        .font(.subheadline)
                        .foregroundColor(theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    if !store.contacts.isEmpty {
                        VStack(spacing: 0) {
                            ForEach(store.contacts) { contact in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(contact.name).font(.headline).foregroundColor(theme.textPrimary)
                                        Text(contact.phone).font(.subheadline).foregroundColor(theme.textSecondary)
                                    }
                                    Spacer()
                                    Button(action: { store.remove(contact) }) {
                                        Image(systemName: "minus.circle.fill")
                                            .font(.title3)
                                            .foregroundColor(theme.textSecondary)
                                    }
                                    .accessibilityLabel("Remove \(contact.name)")
                                }
                                .padding(14)
                            }
                        }
                        .background(theme.surface)
                        .overlay(RoundedRectangle(cornerRadius: theme.cardRadius).stroke(theme.border, lineWidth: 1))
                        .cornerRadius(theme.cardRadius)
                    }

                    Button(action: { presenter.presentContactPicker() }) {
                        Label("Add from Contacts", systemImage: "person.crop.circle.badge.plus")
                    }
                    .buttonStyle(ThemedPrimaryButtonStyle(theme: theme))
                }
                .padding()
            }
        }
        .navigationTitle("Emergency contacts")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Help pages

struct HelpPageView: View {
    let title: String
    let items: [HelpContent.Item]
    @CurrentTheme private var theme

    var body: some View {
        ZStack {
            theme.backgroundView
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                        HStack(alignment: .top, spacing: 14) {
                            Image(systemName: item.icon)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(theme.accent)
                                .frame(width: 26)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.title).font(.headline).foregroundColor(theme.textPrimary)
                                Text(item.text)
                                    .font(.subheadline)
                                    .foregroundColor(theme.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .themedCard(theme, padding: 14)
                    }
                }
                .padding()
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

enum HelpContent {
    struct Item {
        let icon: String
        let title: String
        let text: String
    }

    static let sos: [Item] = [
        Item(icon: "light.max", title: "Start SOS",
             text: "The torch and screen flash SOS in Morse code: three short, three long, three short. Tap again to stop."),
        Item(icon: "speaker.wave.3.fill", title: "Sound",
             text: "Adds a loud whistle-like tone in step with the light. It plays even in silent mode, so turn your volume up. Leave it off if you need to stay quiet."),
        Item(icon: "battery.25", title: "Low power",
             text: "Torch only, with a dim screen and a longer pause between rounds, so the signal lasts much longer. Suggested when your battery drops below 20%."),
        Item(icon: "bell.fill", title: "Signal reminders",
             text: "While you wait for help, a notification every 10 minutes (for 3 hours) says it's time to signal. Lock your phone in between; tapping the reminder runs a 1-minute SOS round."),
        Item(icon: "location.fill", title: "Send my location",
             text: "Texts your coordinates, a map link, the time and your battery level to your emergency contacts. Texts can get through on a weak signal without mobile data."),
        Item(icon: "phone.fill", title: "Call for help",
             text: "Your local emergency numbers for police, ambulance and fire. Travelling? Change the country in Settings. iPhone always asks before it dials."),
        Item(icon: "text.viewfinder", title: "Read out to rescuers",
             text: "Shows your GPS position in large type, as numbers and a Plus Code, to read to an emergency operator. GPS works without mobile signal."),
        Item(icon: "staroflife.fill", title: "Medical info",
             text: "A card for paramedics: blood type, allergies, medicines, conditions and languages. Also set up Medical ID in the Health app so it shows on the Lock Screen."),
        Item(icon: "figure.hiking", title: "Trip plan",
             text: "Text someone where you're going and when you'll be back. SOS Light reminds you to check in, and I'm Back Safe lets them know you're OK."),
        Item(icon: "book.fill", title: "Survival guide",
             text: "Offline first aid and survival steps: bleeding, burns, CPR, broken bones, cold and heat, water, shelter, earthquakes, floods, fire, and battery."),
        Item(icon: "mic.fill", title: "Siri and the Action button",
             text: "Say \"Hey Siri, Start SOS Light\", or add the Start SOS shortcut to your Action button or Control Center.")
    ]

    static let diary: [Item] = [
        Item(icon: "square.and.pencil", title: "Write it down",
             text: "Record what happened as it happens: what you saw, what you did, and where you are. Copy your location from the compass."),
        Item(icon: "exclamationmark.triangle", title: "Set a priority",
             text: "Low for minor concerns, Medium for situations that need attention, High for critical emergencies."),
        Item(icon: "clock", title: "Saved automatically",
             text: "Every entry is saved with the date and time, so you can look back and spot patterns."),
        Item(icon: "square.and.arrow.up", title: "Share an entry",
             text: "Use Export to send an entry by message or email to someone who can help."),
        Item(icon: "lock.fill", title: "Private",
             text: "Diary entries stay on this iPhone. Nothing is collected or uploaded.")
    ]

    static let otherApps: [(icon: String, name: String, url: String)] = [
        ("battery.25", "LBC - Low Battery Camera", "https://apps.apple.com/id/app/low-battery-camera/id6496689003"),
        ("desktopcomputer", "Goodmood Screen Companion", "https://apps.apple.com/id/app/goodmood-screen-companion/id6765573775?mt=12"),
        ("waveform", "LBVR - Low Battery Voice Recorder", "https://apps.apple.com/id/app/lbvr-low-battery-recorder/id6670330613")
    ]
}

// MARK: - Gear button

/// The gear that opens Settings, used in every tab's header.
struct SettingsButton: View {
    var section: SettingsSection?
    var tint: Color = .white
    @CurrentTheme private var theme
    @State private var showing = false

    var body: some View {
        Button(action: open) {
            Image(systemName: "gearshape")
                .font(.system(size: theme.isMidnight ? 22 : 22, weight: .semibold))
                .foregroundColor(theme.isMidnight ? theme.textSecondary : tint)
                .frame(width: 44, height: 44)
                .overlay(
                    Circle()
                        .stroke(theme.isMidnight ? Color.clear : tint.opacity(0.45), lineWidth: 1)
                )
        }
        .accessibilityLabel("Settings")
        .sheet(isPresented: $showing) {
            SettingsView(isPresented: $showing, scrollTo: section)
        }
    }

    // If iOS refused to present (e.g. tapped while another sheet was still
    // closing), `showing` can be stuck at true with nothing on screen.
    // Reset it so the next tap always opens Settings.
    private func open() {
        if showing {
            showing = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { showing = true }
        } else {
            showing = true
        }
    }
}
