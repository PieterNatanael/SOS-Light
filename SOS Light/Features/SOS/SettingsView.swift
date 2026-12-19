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
    @AppStorage(SOSViewModel.soundDefaultsKey) private var soundOn = SOSViewModel.soundOnByDefault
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
                            supporterCard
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
        section(String(localized: "Look")) {
            // Small swatches, four to a row, so the looks don't fill the page.
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 14) {
                ForEach(AppLook.allCases) { option in
                    lookCard(option)
                }
            }
            group {
                NavigationLink(destination: AppIconPickerView()) {
                    rowContent("app.badge.fill", String(localized: "App icon"), detail: iconName)
                }
            }
        }
    }

    // Every look is free.
    private func lookCard(_ option: AppLook) -> some View {
        let selected = theme.look == option
        return Button(action: {
            withAnimation(.easeInOut(duration: 0.25)) { look = option }
        }) {
            VStack(spacing: 6) {
                LookPreview(look: option)
                    .frame(width: 58, height: 58)
                    .overlay(
                        RoundedRectangle(cornerRadius: 17, style: .continuous)
                            .strokeBorder(theme.accent, lineWidth: 2.5)
                            .padding(-5)
                            .opacity(selected ? 1 : 0)
                    )
                    .padding(5)
                Text(option.name)
                    .font(.caption.weight(selected ? .bold : .semibold))
                    .foregroundColor(selected ? theme.textPrimary : theme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(option.name) look")
        .accessibilityHint(option.subtitle)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    // MARK: SOS

    private var sosSection: some View {
        section("SOS") {
            group {
                toggleRow("speaker.wave.3.fill", String(localized: "Sound"), String(localized: "Loud tone with the light, even in silent mode"), isOn: $soundOn)
                divider
                toggleRow("battery.25", String(localized: "Low power"), String(localized: "Torch only, dim screen, longer pauses"), isOn: $lowPower)
                divider
                toggleRow("bell.fill", String(localized: "Signal reminders"), String(localized: "Every \(SignalReminderService.intervalMinutes) min for 3 hours"), isOn: Binding(
                    get: { reminders.isOn },
                    set: { reminders.setOn($0) }
                ))
            }
        }
    }

    // MARK: Safety

    private var safetySection: some View {
        section(String(localized: "Safety")) {
            group {
                NavigationLink(destination: EmergencyContactsSettingsView()) {
                    rowContent("person.2.fill", String(localized: "Emergency contacts"),
                               detail: contacts.contacts.isEmpty ? String(localized: "None") : "\(contacts.contacts.count)")
                }
                divider
                Button(action: { showMedical = true }) {
                    rowContent("staroflife.fill", String(localized: "Medical info"), detail: ResponderInfoStore.shared.info.isEmpty ? String(localized: "Not set") : nil)
                }
                divider
                Button(action: { showCountries = true }) {
                    rowContent("phone.fill", String(localized: "Emergency numbers"),
                               detail: region.map(EmergencyNumbers.countryName) ?? String(localized: "Other country"))
                }
                divider
                Button(action: { showTrip = true }) {
                    rowContent("figure.hiking", String(localized: "Trip plan"), detail: trips.plan == nil ? nil : (trips.isOverdue ? String(localized: "Overdue") : String(localized: "Active")))
                }
                divider
                NavigationLink(destination: SafetyToolsView()) {
                    rowContent(SafetyTools.icon, String(localized: "Safety tools"), detail: nil)
                }
                divider
                Button(action: { showStay = true }) {
                    rowContent("bed.double.fill", String(localized: "Where I'm staying"), detail: stay.info.isEmpty ? String(localized: "Not set") : nil)
                }
                divider
                // Hidden while every language is still held for review.
                if HelpCards.isAvailable {
                    NavigationLink(destination: HelpCardsView()) {
                        rowContent(HelpCards.icon, String(localized: "Help cards"), detail: HelpCards.current(stored: helpLanguage)?.name)
                    }
                    divider
                }
                NavigationLink(destination: TripNumbersView()) {
                    rowContent(TripNumbers.icon, String(localized: "Trip numbers"),
                               detail: tripNumbers.numbers.isEmpty ? String(localized: "None") : "\(tripNumbers.numbers.count)")
                }
                divider
                NavigationLink(destination: FindNearbyView()) {
                    rowContent(FindNearby.icon, String(localized: "Find nearby"), detail: FindNearby.app(stored: nearbyApp).name)
                }
                divider
                NavigationLink(destination: TravelChecklistView()) {
                    rowContent(TravelChecklist.icon, String(localized: "Before you travel"), detail: checklist.progressText)
                }
            }
        }
    }

    // MARK: Help

    private var helpSection: some View {
        section(String(localized: "Help")) {
            group {
                NavigationLink(destination: HelpPageView(title: String(localized: "How SOS Light works"), items: HelpContent.sos)) {
                    rowContent("light.max", String(localized: "How SOS Light works"))
                }
                divider
                NavigationLink(destination: HelpPageView(title: String(localized: "SOS Log"), items: HelpContent.diary)) {
                    rowContent("square.and.pencil", String(localized: "Using the SOS Log"))
                }
                divider
                Button(action: { showGuide = true }) {
                    rowContent("book.fill", String(localized: "Survival guide"))
                }
            }
        }
    }

    // MARK: Support

    // MARK: Supporter (top of the page)

    /// Becoming a Supporter, first thing on the page. A Supporter sees a
    /// thank-you instead, with the tip jar still one tap away.
    private var supporterCard: some View {
        Button(action: { showSupport = true }) {
            HStack(spacing: 14) {
                if theme.isModern {
                    CatMascot(pose: .stoic, height: 64)
                } else {
                    Image(systemName: "heart.circle.fill")
                        .font(.system(size: 34))
                        .foregroundColor(theme.accent)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(store.isSupporter ? "SOS Light Supporter" : String(localized: "Become a Supporter"))
                        .font(.headline)
                        .foregroundColor(theme.textPrimary)
                    Text(store.isSupporter
                         ? String(localized: "Thank you for keeping it free for everyone. Tap to leave another tip.")
                         : String(localized: "Unlock icon colours, more breathing and unlimited jokes. Every safety feature stays free."))
                        .font(.caption)
                        .foregroundColor(theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                Image(systemName: store.isSupporter ? "heart.fill" : "chevron.right")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(theme.accent)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .themedCard(theme, padding: 14)
            .overlay(
                RoundedRectangle(cornerRadius: theme.cardRadius)
                    .stroke(theme.accent.opacity(store.isSupporter ? 0.35 : 0.8), lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(store.isSupporter ? String(localized: "SOS Light Supporter. Leave another tip") : String(localized: "Become a Supporter"))
    }

    private var supportSection: some View {
        section(String(localized: "More")) {
            group {
                Button(action: {
                    if let url = URL(string: "https://apps.apple.com/app/6504213303?action=write-review") {
                        UIApplication.shared.open(url)
                    }
                }) {
                    rowContent("star.fill", String(localized: "Rate SOS Light"), external: true)
                }
            }
            Text(theme.label(String(localized: "Also from us")))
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
                    rowContent("square.grid.2x2.fill", String(localized: "More apps from us"), subtitle: "gogoodmood.com/apps", external: true)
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
            .tactileWell(.idle(theme), radius: theme.cardRadius)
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
        .toggleStyle(TactileToggleStyle(theme: theme))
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
/// A small swatch of a look: its body colour with a tiny SOS lamp and the
/// look's "on" light, like the device itself.
private struct LookPreview: View {
    let look: AppLook

    var body: some View {
        let t = Theme(look: look)
        let flat = !t.isModern
        let shape = RoundedRectangle(cornerRadius: 13, style: .continuous)
        return ZStack {
            shape.fill(flat ? AnyShapeStyle(Color.black)
                            : AnyShapeStyle(LinearGradient(colors: [t.background, t.background.darker(0.22)],
                                                           startPoint: .top, endPoint: .bottom)))
            // The lamp: dark bezel, silver ring, the look's lens colour.
            Circle()
                .fill(flat ? Color.clear : Color(white: 0.15))
                .overlay(Circle().strokeBorder(flat ? Color.white : Color(white: 0.75), lineWidth: flat ? 1.5 : 2))
                .overlay(Circle().fill(t.shutter).padding(flat ? 6 : 5))
                .frame(width: 30, height: 30)
                .shadow(color: .black.opacity(flat ? 0 : 0.35), radius: 2, y: 1.5)
            // The "on" light, top right.
            Circle()
                .fill(flat ? Color.white : t.ring)
                .frame(width: 7, height: 7)
                .offset(x: 18, y: -18)
        }
        .overlay(shape.strokeBorder(flat ? Color.white.opacity(0.6) : Color.white.opacity(0.12), lineWidth: 1))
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
                        .tactileWell(.idle(theme), radius: theme.cardRadius)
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
        icon: HelpCards.icon, title: String(localized: "Help cards"),
        text: String(localized: "Sentences such as \"Please call the police\" and \"I am lost\", shown full screen in the local language with English underneath, to hold up to someone nearby. They work offline. Find them here in Settings and in the Survival Guide."))

    private static let sosItems: [Item] = [
        Item(icon: "light.max", title: String(localized: "Start SOS"),
             text: String(localized: "The torch and screen flash SOS in Morse code: three short, three long, three short. After a few seconds the buttons fade away so the whole screen flashes; tap anywhere to bring them back, then tap Stop to end it.")),
        Item(icon: "flashlight.on.fill", title: String(localized: "Torch"),
             text: String(localized: "A plain, steady torch for seeing in the dark. Flip the switch on the SOS screen to turn it on or off. It switches off when SOS starts, because SOS uses the torch to flash.")),
        Item(icon: "speaker.wave.3.fill", title: String(localized: "Sound"),
             text: String(localized: "Adds a loud whistle-like tone in step with the light. It plays even in silent mode, so turn your volume up. Leave it off if you need to stay quiet.")),
        Item(icon: "battery.25", title: String(localized: "Low power"),
             text: String(localized: "Torch only, with a dim screen and a longer pause between rounds, so the signal lasts much longer. Suggested when your battery drops below 20%.")),
        Item(icon: "bell.fill", title: String(localized: "Signal reminders"),
             text: String(localized: "While you wait for help, a notification every 10 minutes (for 3 hours) says it's time to signal. Lock your phone in between; tapping the reminder runs a 1-minute SOS round.")),
        Item(icon: "location.fill", title: String(localized: "Send my location"),
             text: String(localized: "Texts your coordinates, a map link, the time and your battery level to your emergency contacts. Texts can get through on a weak signal without mobile data.")),
        Item(icon: "phone.fill", title: String(localized: "Call for help"),
             text: String(localized: "Your local emergency numbers for police, ambulance and fire. Travelling? Change the country in Settings. iPhone always asks before it dials.")),
        Item(icon: "text.viewfinder", title: String(localized: "Read out to rescuers"),
             text: String(localized: "Shows your GPS position in large type, as numbers and a Plus Code, to read to an emergency operator. GPS works without mobile signal.")),
        Item(icon: "staroflife.fill", title: String(localized: "Medical info"),
             text: String(localized: "A card for paramedics: blood type, allergies, medicines, conditions and languages. Also set up Medical ID in the Health app so it shows on the Lock Screen.")),
        Item(icon: "figure.hiking", title: String(localized: "Trip plan"),
             text: String(localized: "Text someone where you're going and when you'll be back. SOS Light reminds you to check in, and I'm Back Safe lets them know you're OK. For a walk home or a taxi ride, choose Quick check-in: 15 to 60 minutes.")),
        Item(icon: LoudAlarm.icon, title: String(localized: "Loud alarm"),
             text: String(localized: "The megaphone key sounds a siren at full volume at once, even in silent mode, to draw attention. Tap Stop alarm to end it. It stops if you lock the phone or leave SOS Light.")),
        Item(icon: FakeCallStore.icon, title: String(localized: "Fake call"),
             text: String(localized: "The key with the incoming call starts a fake call: your phone rings with a caller after a short wait, 30 seconds unless you change it. Tap Cancel to stop it. Nobody is called. Set the caller's name and the wait in Settings › Safety tools.")),
        Item(icon: SafetyTools.icon, title: String(localized: "Safety tools"),
             text: String(localized: "For when you feel unsafe: a loud alarm that starts with one tap, a fake phone call that rings after 10 seconds to 5 minutes, and a quick check-in. The alarm and the call screen only sound while SOS Light is open; with the phone locked the fake call arrives as a notification. None of them calls anyone. Find them here in Settings and in the Survival Guide.")),
        Item(icon: "bed.double.fill", title: String(localized: "Where I'm staying"),
             text: String(localized: "Save your hotel's name and address before you go out. If you get lost, show the card in large type to a taxi driver or shop staff, or open walking directions in Maps. Tap Save This Spot while you are there, and Point Me Back shows an arrow and the distance to it with no internet.")),
        Item(icon: TripNumbers.icon, title: String(localized: "Trip numbers"),
             text: String(localized: "Keep your embassy, your travel insurer and policy number, your bank's lost-card line and a local contact in one place, with tap to call. Find them here in Settings and in the Survival Guide. Keep a paper copy too, in case it is your phone that goes missing.")),
        Item(icon: FindNearby.icon, title: String(localized: "Find nearby"),
             text: String(localized: "Searches Apple Maps or Google Maps for the nearest hospital, pharmacy, police station or embassy. It needs internet, or a map of the area downloaded in that app. Find it here in Settings and in the Survival Guide.")),
        Item(icon: "checklist", title: String(localized: "Before you travel"),
             text: String(localized: "A checklist to finish at home: save your hotel, set the country's emergency numbers, download an offline map, copy your passport and more. Find it here in Settings and in the Survival Guide.")),
        Item(icon: "location.north.circle.fill", title: String(localized: "Compass"),
             text: String(localized: "Shows which way you're facing. Tap Hold This Direction to keep walking straight: it tells you when to turn left or right, and Go Back flips it to return the way you came. If it says the compass may be off, move away from metal and wave your iPhone in a figure-8.")),
        Item(icon: "book.fill", title: String(localized: "Survival guide"),
             text: String(localized: "Offline steps for the outdoors, city and travel, and disasters: being lost in the wild or in a city, signalling, cold and heat, beach flags, theft and scams abroad, taxis, road accidents, earthquakes, floods, fire, and making your battery last.")),
        Item(icon: "mic.fill", title: String(localized: "Siri and the Action button"),
             text: String(localized: "Say \"Hey Siri, Start SOS Light\", or add the Start SOS shortcut to your Action button or Control Center."))
    ]

    static let diary: [Item] = [
        Item(icon: "square.and.pencil", title: String(localized: "Write it down"),
             text: String(localized: "Type what happened, or tap a quick-log button such as Stopped here or Signalled for help. One tap saves an entry.")),
        Item(icon: "location.fill", title: String(localized: "Position and battery added for you"),
             text: String(localized: "Every entry records the time, your GPS position and your battery level, so there's nothing to copy. GPS works without mobile signal.")),
        Item(icon: "point.topleft.down.curvedto.point.bottomright.up", title: String(localized: "Your route"),
             text: String(localized: "The newest entry is at the top. Each one shows how far and which way you moved since the entry before, so rescuers can follow your route.")),
        Item(icon: "exclamationmark.triangle", title: String(localized: "How urgent?"),
             text: String(localized: "Just a note for anything worth recording. Need help soon when things are getting worse. Emergency when someone needs help now.")),
        Item(icon: "square.and.arrow.up", title: String(localized: "Share"),
             text: String(localized: "Touch and hold an entry to share it or copy its position. Export All sends the whole log, with map links, by message or email.")),
        Item(icon: "lock.fill", title: String(localized: "Private"),
             text: String(localized: "Log entries stay on this iPhone. Nothing is collected or uploaded."))
    ]

    static let otherApps: [(icon: String, name: String, tagline: String?, url: String)] = [
        ("battery.25", "LBC - Low Battery Camera", nil, "https://apps.apple.com/id/app/low-battery-camera/id6496689003"),
        ("timer", "Time Tell", String(localized: "Hear the time, keep your focus."), "https://apps.apple.com/app/time-tell-interval-timer/id6479016269"),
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
        // A raised cap, like the header buttons on the SOS tab.
        TactileIconCap(systemName: "gearshape.fill", theme: theme, action: open)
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
    // Every icon is the tuxedo cat; they differ in the colour behind it.
    // The raw values are asset names. Midnight, Ocean and Forest keep the
    // names of the old text icons, so a Supporter who chose one of those
    // gets the matching cat after updating, with no prompt.
    case standard = "Default"
    case midnight = "Midnight"
    case ocean = "Ocean"
    case forest = "Forest"
    case twilight = "Twilight"
    case steel = "Steel"
    case coyote = "Coyote"
    case glacier = "Glacier"

    var id: String { rawValue }
    var name: String {
        switch self {
        case .standard: return "Clay"
        case .midnight: return "Graphite"
        case .ocean: return "Harbor"
        case .forest: return "Moss"
        default: return rawValue
        }
    }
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
                    Text("Choose the colour behind the cat on your Home Screen. Clay is free; the other colours are a Supporter extra.")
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
                            .accessibilityLabel("\(option.name) icon\(locked ? String(localized: ", Supporter extra") : "")")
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
            errorMessage = String(localized: "This iPhone doesn't support changing the app icon.")
            return
        }
        UIApplication.shared.setAlternateIconName(option.iconName) { error in
            DispatchQueue.main.async {
                if let error {
                    errorMessage = String(localized: "Couldn't change the icon: \(error.localizedDescription)")
                } else {
                    selected = option
                }
            }
        }
    }
}
