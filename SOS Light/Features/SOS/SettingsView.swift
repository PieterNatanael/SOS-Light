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
    @AppStorage(AppLook.storageKey) private var look: AppLook = AppLook.standard
    @AppStorage(SOSViewModel.soundDefaultsKey) private var soundOn = false
    @AppStorage(SOSViewModel.lowPowerDefaultsKey) private var lowPower = false
    @ObservedObject private var reminders = SignalReminderService.shared
    @ObservedObject private var contacts = EmergencyContactsStore.shared
    @ObservedObject private var trips = TripPlanStore.shared
    @ObservedObject private var stay = StayInfoStore.shared
    @ObservedObject private var checklist = TravelChecklistStore.shared
    @ObservedObject private var tripNumbers = TripNumbersStore.shared
    @AppStorage(HelpCards.storageKey) private var helpLanguage = ""
    @AppStorage(FindNearby.storageKey) private var nearbyApp = MapsApp.apple.rawValue
    @ObservedObject private var store = SubscriptionManager.shared

    @State private var region: String? = EmergencyNumbers.currentRegion
    @State private var showCountries = false
    @State private var showMedical = false
    @State private var showTrip = false
    @State private var showStay = false
    @State private var showGuide = false
    @State private var showSupport = false
    @State private var iconName = AppIconOption.current.name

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
                        iconName = AppIconOption.current.name
                        // The Before You Travel checklist can change the country too.
                        region = EmergencyNumbers.currentRegion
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
        .accentColor(theme.isModern ? theme.accent : nil)
        .sheet(isPresented: $showCountries) {
            CountryPickerView(selection: $region, isPresented: $showCountries)
        }
        .sheet(isPresented: $showTrip) { TripPlanView(isPresented: $showTrip) }
        .background(EmptyView().sheet(isPresented: $showGuide) { SurvivalGuideView(isPresented: $showGuide) })
        .background(EmptyView().sheet(isPresented: $showSupport) { SOSRelaxSubscriptionView(isPresented: $showSupport) })
        .fullScreenCover(isPresented: $showMedical) { ResponderCardView(isPresented: $showMedical) }
        .background(EmptyView().fullScreenCover(isPresented: $showStay) { StayCardView(isPresented: $showStay) })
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
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(AppLook.allCases) { option in
                    lookCard(option)
                }
            }
            group {
                NavigationLink(destination: AppIconPickerView()) {
                    rowContent("app.badge.fill", "App icon", detail: iconName)
                }
            }
        }
    }

    private func lookCard(_ option: AppLook) -> some View {
        let locked = option.requiresSupporter && !store.isSupporter
        let selected = theme.look == option
        return Button(action: {
            if locked {
                showSupport = true
            } else {
                withAnimation(.easeInOut(duration: 0.25)) { look = option }
            }
        }) {
            VStack(alignment: .leading, spacing: 8) {
                LookPreview(look: option)
                    .overlay(alignment: .topTrailing) {
                        if locked {
                            Image(systemName: "lock.fill")
                                .font(.caption.bold())
                                .foregroundColor(.white)
                                .padding(6)
                                .background(Color.black.opacity(0.55))
                                .clipShape(Circle())
                                .padding(6)
                        }
                    }
                Text(option.name).font(.headline).foregroundColor(theme.textPrimary)
                Text(locked ? "Supporter extra" : option.subtitle)
                    .font(.caption)
                    .foregroundColor(theme.textSecondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .background(theme.surface)
            .overlay(
                RoundedRectangle(cornerRadius: theme.cardRadius)
                    .stroke(selected ? theme.accent : theme.border, lineWidth: selected ? 2 : 1)
            )
            .cornerRadius(theme.cardRadius)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(option.name) look\(locked ? ", Supporter extra" : "")")
        .accessibilityAddTraits(selected ? .isSelected : [])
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
                divider
                NavigationLink(destination: SafetyToolsView()) {
                    rowContent(SafetyTools.icon, "Safety tools", detail: nil)
                }
                divider
                Button(action: { showStay = true }) {
                    rowContent("bed.double.fill", "Where I'm staying", detail: stay.info.isEmpty ? "Not set" : nil)
                }
                divider
                // Hidden while every language is still held for review.
                if HelpCards.isAvailable {
                    NavigationLink(destination: HelpCardsView()) {
                        rowContent(HelpCards.icon, "Help cards", detail: HelpCards.current(stored: helpLanguage)?.name)
                    }
                    divider
                }
                NavigationLink(destination: TripNumbersView()) {
                    rowContent(TripNumbers.icon, "Trip numbers",
                               detail: tripNumbers.numbers.isEmpty ? "None" : "\(tripNumbers.numbers.count)")
                }
                divider
                NavigationLink(destination: FindNearbyView()) {
                    rowContent(FindNearby.icon, "Find nearby", detail: FindNearby.app(stored: nearbyApp).name)
                }
                divider
                NavigationLink(destination: TravelChecklistView()) {
                    rowContent(TravelChecklist.icon, "Before you travel", detail: checklist.progressText)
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
                NavigationLink(destination: HelpPageView(title: "SOS Log", items: HelpContent.diary)) {
                    rowContent("square.and.pencil", "Using the SOS Log")
                }
                divider
                Button(action: { showGuide = true }) {
                    rowContent("book.fill", "Survival guide")
                }
            }
        }
    }

    // MARK: Support

    private var supportSection: some View {
        section("Support") {
            if store.isSupporter {
                HStack(spacing: 12) {
                    Image(systemName: "heart.circle.fill")
                        .font(.system(size: 28))
                        .foregroundColor(theme.accent)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("SOS Light Supporter").font(.headline).foregroundColor(theme.textPrimary)
                        Text("Thank you for keeping it free for everyone.")
                            .font(.caption)
                            .foregroundColor(theme.textSecondary)
                    }
                }
                .themedCard(theme, padding: 14)
            }
            group {
                Button(action: { showSupport = true }) {
                    rowContent("heart.fill", store.isSupporter ? "Leave another tip" : "Support SOS Light", detail: "Tip jar")
                }
                divider
                Button(action: {
                    if let url = URL(string: "https://apps.apple.com/app/6504213303?action=write-review") {
                        UIApplication.shared.open(url)
                    }
                }) {
                    rowContent("star.fill", "Rate SOS Light", external: true)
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
                        rowContent(app.icon, app.name, subtitle: app.tagline, external: true)
                    }
                }
                divider
                Button(action: {
                    if let url = URL(string: HelpContent.allAppsURL) { UIApplication.shared.open(url) }
                }) {
                    rowContent("square.grid.2x2.fill", "More apps from us", subtitle: "gogoodmood.com/apps", external: true)
                }
            }
        }
    }

    // MARK: Building blocks

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(theme.label(title))
                .font(theme.isModern ? .title3.bold() : .caption.bold())
                .tracking(theme.isModern ? 0 : 1)
                .foregroundColor(theme.isModern ? theme.textPrimary : theme.textSecondary)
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
            .fill(theme.isModern ? theme.elevated : Color.white.opacity(0.12))
            .frame(height: 1)
            .padding(.leading, 52)
    }

    private func rowContent(_ icon: String, _ title: String, subtitle: String? = nil,
                            detail: String? = nil, external: Bool = false) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(theme.accent)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.body)
                    .foregroundColor(theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                if let subtitle {
                    Text(subtitle)
                        .font(.footnote)
                        .foregroundColor(theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .layoutPriority(1)
            Spacer(minLength: 8)
            if let detail {
                Text(detail)
                    .font(.subheadline)
                    .foregroundColor(theme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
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
        .toggleStyle(SwitchToggleStyle(tint: theme.isModern ? theme.accent : .green))
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
    }
}

// MARK: - Look preview

// Tiny drawing of the SOS screen in each look, for the picker: three caps
// in a pocket (the middle one "on"), the big SOS button and two keys.
private struct LookPreview: View {
    let look: AppLook

    var body: some View {
        let t = Theme(look: look)
        let flat = !t.isModern
        return VStack(spacing: 6) {
            HStack(spacing: 4) {
                ForEach(0..<3) { index in
                    Circle()
                        .fill(flat ? (index == 1 ? Color.white : Color.clear) : t.cap)
                        .overlay(Circle().strokeBorder(flat ? Color.white.opacity(0.7)
                                                       : (index == 1 ? t.ring : Color.clear),
                                                       lineWidth: flat ? 1 : 1.5))
                        .background(Circle().fill(flat ? Color.clear : t.cap.darker(0.45)).offset(y: 1.5))
                        .frame(width: 10, height: 10)
                }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
            .background(RoundedRectangle(cornerRadius: 5).fill(flat ? Color.clear : t.well))
            Circle()
                .fill(t.shutter)
                .background(Circle().fill(flat ? Color.clear : t.shutter.darker(0.42)).offset(y: 2.5))
                .frame(width: 34, height: 34)
            HStack(spacing: 4) {
                ForEach(0..<2) { _ in
                    RoundedRectangle(cornerRadius: flat ? 5 : 3)
                        .fill(flat ? Color.clear : t.key)
                        .overlay(RoundedRectangle(cornerRadius: 5).stroke(flat ? Color.white : Color.clear, lineWidth: 1))
                }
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

    /// Help Cards has its entry only while it is available.
    static var sos: [Item] {
        guard HelpCards.isAvailable,
              let index = sosItems.firstIndex(where: { $0.icon == TripNumbers.icon }) else { return sosItems }
        var items = sosItems
        items.insert(helpCards, at: index)
        return items
    }

    private static let helpCards = Item(
        icon: HelpCards.icon, title: "Help cards",
        text: "Sentences such as \"Please call the police\" and \"I am lost\", shown full screen in the local language with English underneath, to hold up to someone nearby. They work offline. Find them here in Settings and in the Survival Guide.")

    private static let sosItems: [Item] = [
        Item(icon: "light.max", title: "Start SOS",
             text: "The torch and screen flash SOS in Morse code: three short, three long, three short. After a few seconds the buttons fade away so the whole screen flashes; tap anywhere to bring them back, then tap Stop to end it."),
        Item(icon: "flashlight.on.fill", title: "Torch",
             text: "A plain, steady torch for seeing in the dark. Flip the switch on the SOS screen to turn it on or off. It switches off when SOS starts, because SOS uses the torch to flash."),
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
             text: "Text someone where you're going and when you'll be back. SOS Light reminds you to check in, and I'm Back Safe lets them know you're OK. For a walk home or a taxi ride, choose Quick check-in: 15 to 60 minutes."),
        Item(icon: SafetyTools.icon, title: "Safety tools",
             text: "For when you feel unsafe: a loud alarm that starts with one tap, a fake phone call that rings after 10 seconds to 5 minutes, and a quick check-in. The alarm and the call screen only sound while SOS Light is open; with the phone locked the fake call arrives as a notification. None of them calls anyone. Find them here in Settings and in the Survival Guide."),
        Item(icon: "bed.double.fill", title: "Where I'm staying",
             text: "Save your hotel's name and address before you go out. If you get lost, show the card in large type to a taxi driver or shop staff, or open walking directions in Maps. Tap Save This Spot while you are there, and Point Me Back shows an arrow and the distance to it with no internet."),
        Item(icon: TripNumbers.icon, title: "Trip numbers",
             text: "Keep your embassy, your travel insurer and policy number, your bank's lost-card line and a local contact in one place, with tap to call. Find them here in Settings and in the Survival Guide. Keep a paper copy too, in case it is your phone that goes missing."),
        Item(icon: FindNearby.icon, title: "Find nearby",
             text: "Searches Apple Maps or Google Maps for the nearest hospital, pharmacy, police station or embassy. It needs internet, or a map of the area downloaded in that app. Find it here in Settings and in the Survival Guide."),
        Item(icon: "checklist", title: "Before you travel",
             text: "A checklist to finish at home: save your hotel, set the country's emergency numbers, download an offline map, copy your passport and more. Find it here in Settings and in the Survival Guide."),
        Item(icon: "location.north.circle.fill", title: "Compass",
             text: "Shows which way you're facing. Tap Hold This Direction to keep walking straight: it tells you when to turn left or right, and Go Back flips it to return the way you came. If it says the compass may be off, move away from metal and wave your iPhone in a figure-8."),
        Item(icon: "book.fill", title: "Survival guide",
             text: "Offline steps for the outdoors, city and travel, and disasters: being lost in the wild or in a city, signalling, cold and heat, beach flags, theft and scams abroad, taxis, road accidents, earthquakes, floods, fire, and making your battery last."),
        Item(icon: "mic.fill", title: "Siri and the Action button",
             text: "Say \"Hey Siri, Start SOS Light\", or add the Start SOS shortcut to your Action button or Control Center.")
    ]

    static let diary: [Item] = [
        Item(icon: "square.and.pencil", title: "Write it down",
             text: "Type what happened, or tap a quick-log button such as Stopped here or Signalled for help. One tap saves an entry."),
        Item(icon: "location.fill", title: "Position and battery added for you",
             text: "Every entry records the time, your GPS position and your battery level, so there's nothing to copy. GPS works without mobile signal."),
        Item(icon: "point.topleft.down.curvedto.point.bottomright.up", title: "Your route",
             text: "The newest entry is at the top. Each one shows how far and which way you moved since the entry before, so rescuers can follow your route."),
        Item(icon: "exclamationmark.triangle", title: "How urgent?",
             text: "Just a note for anything worth recording. Need help soon when things are getting worse. Emergency when someone needs help now."),
        Item(icon: "square.and.arrow.up", title: "Share",
             text: "Touch and hold an entry to share it or copy its position. Export All sends the whole log, with map links, by message or email."),
        Item(icon: "lock.fill", title: "Private",
             text: "Log entries stay on this iPhone. Nothing is collected or uploaded.")
    ]

    static let otherApps: [(icon: String, name: String, tagline: String?, url: String)] = [
        ("battery.25", "LBC - Low Battery Camera", nil, "https://apps.apple.com/id/app/low-battery-camera/id6496689003"),
        ("timer", "Time Tell", "Hear the time, keep your focus.", "https://apps.apple.com/app/time-tell-interval-timer/id6479016269"),
        ("waveform", "LBVR - Low Battery Voice Recorder", nil, "https://apps.apple.com/id/app/lbvr-low-battery-recorder/id6670330613")
    ]

    static let allAppsURL = "https://gogoodmood.com/apps/"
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
                .font(.system(size: theme.isModern ? 22 : 22, weight: .semibold))
                .foregroundColor(theme.isModern ? theme.textSecondary : tint)
                .frame(width: 44, height: 44)
                .overlay(
                    Circle()
                        .stroke(theme.isModern ? Color.clear : tint.opacity(0.45), lineWidth: 1)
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

// MARK: - App icon

enum AppIconOption: String, CaseIterable, Identifiable {
    case standard = "Default"
    case midnight = "Midnight"
    case ocean = "Ocean"
    case forest = "Forest"
    case twilight = "Twilight"

    var id: String { rawValue }
    var name: String { rawValue }
    var requiresSupporter: Bool { self != .standard }

    /// Name in the asset catalog (nil = the primary icon).
    var iconName: String? { self == .standard ? nil : "AppIcon-\(rawValue)" }
    var previewName: String { "IconPreview-\(rawValue)" }

    static var current: AppIconOption {
        let name = UIApplication.shared.alternateIconName
        return allCases.first { $0.iconName == name } ?? .standard
    }
}

struct AppIconPickerView: View {
    @CurrentTheme private var theme
    @ObservedObject private var store = SubscriptionManager.shared
    @State private var selected = AppIconOption.current
    @State private var showSupport = false
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            theme.backgroundView
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Choose the icon on your Home Screen. Alternative icons are a Supporter extra.")
                        .font(.subheadline)
                        .foregroundColor(theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 16)], spacing: 18) {
                        ForEach(AppIconOption.allCases) { option in
                            let locked = option.requiresSupporter && !store.isSupporter
                            Button(action: { choose(option, locked: locked) }) {
                                VStack(spacing: 8) {
                                    Image(option.previewName)
                                        .resizable()
                                        .frame(width: 72, height: 72)
                                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                .stroke(selected == option ? theme.accent : Color.clear, lineWidth: 3)
                                                .padding(-4)
                                        )
                                        .overlay(alignment: .topTrailing) {
                                            if locked {
                                                Image(systemName: "lock.fill")
                                                    .font(.caption2.bold())
                                                    .foregroundColor(.white)
                                                    .padding(5)
                                                    .background(Color.black.opacity(0.6))
                                                    .clipShape(Circle())
                                                    .offset(x: 6, y: -6)
                                            }
                                        }
                                    Text(option.name)
                                        .font(.caption.bold())
                                        .foregroundColor(theme.textPrimary)
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(option.name) icon\(locked ? ", Supporter extra" : "")")
                            .accessibilityAddTraits(selected == option ? .isSelected : [])
                        }
                    }
                    .padding(.top, 6)

                    if let errorMessage {
                        Text(errorMessage).font(.footnote).foregroundColor(theme.textSecondary)
                    }
                }
                .padding()
            }
        }
        .navigationTitle("App icon")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showSupport) { SOSRelaxSubscriptionView(isPresented: $showSupport) }
    }

    private func choose(_ option: AppIconOption, locked: Bool) {
        guard !locked else { showSupport = true; return }
        guard UIApplication.shared.supportsAlternateIcons else {
            errorMessage = "This iPhone doesn't support changing the app icon."
            return
        }
        UIApplication.shared.setAlternateIconName(option.iconName) { error in
            DispatchQueue.main.async {
                if let error {
                    errorMessage = "Couldn't change the icon: \(error.localizedDescription)"
                } else {
                    selected = option
                }
            }
        }
    }
}
