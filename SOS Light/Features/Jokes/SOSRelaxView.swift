import SwiftUI

// SOS Relax — "Calm while you wait".
// Everything here works offline and is light on battery: guided breathing,
// built-in jokes and riddles, and practical steps for waiting to be found.
// In a likely emergency (SOS used recently, or battery low) there is no
// daily limit and no subscribe prompt.
struct SOSRelaxView: View {
    @Environment(\.deviceIsWide) private var isWide

    @ViewBuilder
    private var sectionView: some View {
        switch section {
        case .breathe:
            BreathingView()
        case .laugh:
            laughSection
        case .wait:
            waitingSection
        }
    }
    @CurrentTheme private var theme
    private enum Section: String, CaseIterable, Identifiable {
        case breathe = "Breathe"
        case laugh = "Laugh"
        case wait = "While You Wait"
        var id: String { rawValue }

        /// What's shown and read out; the rawValue stays the id.
        var label: String {
            switch self {
            case .breathe: return String(localized: "Breathe")
            case .laugh: return String(localized: "Laugh")
            case .wait: return String(localized: "While You Wait")
            }
        }
    }

    private enum LaughKind: String, CaseIterable, Identifiable {
        case jokes = "Jokes"
        case riddles = "Riddles"
        var id: String { rawValue }

        /// What's shown on the key; the rawValue stays the id.
        var label: String {
            switch self {
            case .jokes: return String(localized: "Jokes")
            case .riddles: return String(localized: "Riddles")
            }
        }
    }

    @State private var section: Section = .laugh
    @State private var laughKind: LaughKind = .jokes
    @State private var current: Joke?
    @State private var showAnswer = false
    @State private var showingSheet = false
    @State private var showUpgradeAlert = false
    @State private var isEmergency = false
    @State private var groundingStep = 0
    @State private var showGuide = false

    @ObservedObject private var subscriptionManager = SubscriptionManager.shared
    @StateObject private var battery = BatteryMonitor()

    private let dailyLimit = 3
    private let jokeCountKey = "jokeCount"
    private let lastUsedDateKey = "lastUsedDate"

    var body: some View {
        ScrollView {
            // The same rugged device as the SOS tab: a body in the look's
            // colour, keys in dark trays, words on an amber display.
            Group {
                if isWide {
                    // Sideways: the mode keys on the left, the chosen
                    // section on the right.
                    HStack(alignment: .top, spacing: 26) {
                        VStack(spacing: 14) {
                            header
                            batteryNote
                            modeTray
                            footer
                        }
                        .frame(maxWidth: .infinity)
                        sectionView
                            .frame(maxWidth: .infinity)
                    }
                } else {
                    VStack(spacing: 14) {
                        header
                        batteryNote
                        modeTray
                        BeaconGroove()
                            .padding(.horizontal, 2)
                        sectionView
                        footer
                    }
                }
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 18)
            .frame(maxWidth: .infinity)
        }
        .sheet(isPresented: $showingSheet) {
            SOSRelaxSubscriptionView(isPresented: $showingSheet)
        }
        .alert(isPresented: $showUpgradeAlert) {
            Alert(
                title: Text("Daily Limit Reached"),
                message: Text("Free: 3 jokes or riddles per day. Box breathing and the waiting guide are always free. Supporters get unlimited jokes and riddles, plus 4-7-8 and Calm breathing."),
                primaryButton: .default(Text("Become a Supporter")) {
                    showingSheet = true
                },
                secondaryButton: .cancel(Text("Maybe Later"))
            )
        }
        .onAppear {
            isEmergency = EmergencyContext.isLikelyEmergency
            // In a likely emergency, open on breathing rather than jokes.
            if isEmergency && current == nil {
                section = .breathe
            }
            resetIfNewDay()
            Task {
                await subscriptionManager.loadProducts()
            }
        }
    }

    private var palette: TactilePalette { .idle(theme) }

    /// Behind the device: a shade darker than the look, as on the SOS tab.
    private var backdrop: Color {
        theme.isModern ? theme.background.darker(0.4) : .black
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            BeaconStamp(text: String(localized: "SOS·Relax"), size: 17, palette: palette)
                .accessibilityLabel("SOS Relax")
                .accessibilityAddTraits(.isHeader)
            Text("Calm while you wait · works offline")
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundColor(palette.label.opacity(0.75))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 2)
    }

    @ViewBuilder
    private var batteryNote: some View {
        if let percent = battery.percentText, battery.shouldSuggestLowPower {
            BeaconScreen(palette: palette) {
                Label("Battery \(percent). Lock your screen when you can, to save power for signalling.",
                      systemImage: "battery.25")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .beaconInk(palette)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: Modes

    private var modeTray: some View {
        HStack(spacing: 6) {
            modeKey(.breathe, icon: "wind", title: String(localized: "Breathe"))
            modeKey(.laugh, icon: "face.smiling", title: String(localized: "Laugh"))
            modeKey(.wait, icon: "hourglass", title: String(localized: "Wait"))
        }
        .beaconTray(palette)
    }

    private func modeKey(_ option: Section, icon: String, title: String) -> some View {
        BeaconTrayKey(systemImage: icon, title: title, palette: palette, height: 54,
                      latched: section == option, stacked: true) {
            guard section != option else { return }
            UISelectionFeedbackGenerator().selectionChanged()
            withAnimation(.easeInOut(duration: 0.2)) { section = option }
        }
        .accessibilityLabel(option.label)
    }

    // MARK: Laugh

    private var laughSection: some View {
        VStack(spacing: 12) {
            HStack(spacing: 6) {
                kindKey(.jokes, icon: "theatermasks.fill")
                kindKey(.riddles, icon: "questionmark.bubble.fill")
            }
            .beaconTray(palette)

            BeaconScreen(palette: palette, minHeight: 176) {
                VStack(alignment: .leading, spacing: 10) {
                    BeaconScreenHeader(title: laughKind == .riddles ? String(localized: "Riddle") : String(localized: "Joke"),
                                       trailing: remainingFreeToday.map { String(localized: "\($0) free today") },
                                       lit: current != nil, palette: palette)
                    // Long jokes scroll inside the display (drag the text or
                    // the rail) instead of stretching it or being cut off.
                    BeaconScrollArea(palette: palette, height: isWide ? 220 : 126,
                                     resetKey: AnyHashable(current?.setup ?? laughKind.rawValue),
                                     revealEnd: showAnswer) {
                    Group {
                        if let current {
                            VStack(alignment: .leading, spacing: 10) {
                                Text(current.setup)
                                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                                    .beaconInk(palette)
                                if showAnswer {
                                    Text("› " + current.punchline)
                                        .font(.system(size: 16, weight: .bold, design: .rounded))
                                        .beaconInk(palette)
                                        .transition(.opacity)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .id(current.setup)
                            .transition(.opacity)
                        } else {
                            Text(laughKind == .riddles
                                 ? String(localized: "Press the key below for a riddle to think about.")
                                 : String(localized: "Press the key below for a light-hearted joke."))
                                .font(.system(size: 15, weight: .semibold, design: .rounded))
                                .beaconInk(palette, dim: true)
                        }
                    }
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .animation(.easeInOut(duration: 0.25), value: showAnswer)
                .animation(.easeInOut(duration: 0.25), value: current?.setup)
            }
            .accessibilityElement(children: .combine)

            // The jokes stay in English: the wordplay doesn't survive translation.
            if Bundle.main.preferredLocalizations.first?.hasPrefix("en") == false {
                Text("Jokes and riddles are in English, because the wordplay doesn't translate.")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundColor(palette.label.opacity(0.75))
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 2)
            }

            HStack(spacing: 6) {
                BeaconTrayKey(systemImage: "eye.fill",
                              title: laughKind == .riddles ? String(localized: "Answer") : String(localized: "Punchline"),
                              palette: palette, enabled: current != nil && !showAnswer) {
                    showAnswer = true
                }
                BeaconTrayKey(systemImage: "sparkles",
                              title: laughKind == .riddles ? String(localized: "New riddle") : String(localized: "New joke"),
                              palette: palette) {
                    nextItem()
                }
            }
            .beaconTray(palette)

            // The cat tells the joke with a straight face, below the keys.
            CatMascot(pose: .deadpanHead, height: 126)
                .frame(maxWidth: .infinity)
                .padding(.top, 2)
        }
    }

    private func kindKey(_ kind: LaughKind, icon: String) -> some View {
        BeaconTrayKey(systemImage: icon, title: kind.label, palette: palette, height: 42,
                      latched: laughKind == kind) {
            guard laughKind != kind else { return }
            UISelectionFeedbackGenerator().selectionChanged()
            laughKind = kind
            current = nil
            showAnswer = false
        }
    }

    // MARK: While you wait

    private var waitingSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Waiting for help")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(palette.label)
                    Text("Stay calm and stay where you are. These steps help.")
                        .font(.subheadline)
                        .foregroundColor(palette.label.opacity(0.8))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                CatMascot(pose: .stoic, height: 104)
            }
            .accessibilityElement(children: .combine)
            ForEach(Array(CalmContent.waitingSteps.enumerated()), id: \.offset) { _, step in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: step.icon)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(palette.flat ? palette.glyph : palette.accent)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(palette.flat ? Color.clear : BeaconColors.tray))
                        .overlay(Circle().strokeBorder(palette.flat ? palette.outline
                                                                    : Color.white.opacity(0.1), lineWidth: 1))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(step.title)
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(palette.label)
                        Text(step.detail)
                            .font(.subheadline)
                            .foregroundColor(palette.label.opacity(0.8))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .accessibilityElement(children: .combine)
            }

            BeaconScreen(palette: palette) {
                VStack(alignment: .leading, spacing: 10) {
                    BeaconScreenHeader(title: String(localized: "Feeling panicky? 5-4-3-2-1"),
                                       trailing: "\(groundingStep + 1)/\(CalmContent.groundingSteps.count)",
                                       palette: palette)
                    Text(CalmContent.groundingSteps[groundingStep])
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .beaconInk(palette)
                        .fixedSize(horizontal: false, vertical: true)
                        .id(groundingStep)
                        .transition(.opacity)
                }
                .animation(.easeInOut(duration: 0.25), value: groundingStep)
            }
            .accessibilityElement(children: .combine)

            HStack(spacing: 6) {
                BeaconTrayKey(systemImage: groundingStep < CalmContent.groundingSteps.count - 1
                                  ? "arrow.right" : "arrow.counterclockwise",
                              title: groundingStep < CalmContent.groundingSteps.count - 1 ? String(localized: "Next") : String(localized: "Start again"),
                              palette: palette) {
                    groundingStep = (groundingStep + 1) % CalmContent.groundingSteps.count
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                }
                BeaconTrayKey(systemImage: "book.fill", title: String(localized: "Guide"), palette: palette) {
                    showGuide = true
                }
                .accessibilityLabel("Open Survival Guide")
            }
            .beaconTray(palette)
            .sheet(isPresented: $showGuide) {
                SurvivalGuideView(isPresented: $showGuide)
            }
        }
    }

    // MARK: Footer

    @ViewBuilder
    private var footer: some View {
        if subscriptionManager.isSupporter {
            Text("You are recognized as an SOS Light Supporter. Thank you.")
                .foregroundColor(palette.label.opacity(0.85))
                .font(.footnote)
                .multilineTextAlignment(.center)
        }

        // No sales pitch for someone who may be waiting for rescue.
        if !isEmergency {
            BeaconTrayKey(systemImage: "heart.fill", title: String(localized: "Love SOS Light?"), palette: palette, height: 40) {
                showingSheet = true
            }
            .frame(maxWidth: 220)
            .beaconTray(palette)
            .padding(.top, 4)
        }
    }

    // MARK: Logic

    private var hasUnlimited: Bool {
        subscriptionManager.isSupporter || isEmergency
    }

    private var remainingFreeToday: Int? {
        guard !hasUnlimited else { return nil }
        return max(0, dailyLimit - UserDefaults.standard.integer(forKey: jokeCountKey))
    }

    private func nextItem() {
        isEmergency = EmergencyContext.isLikelyEmergency
        resetIfNewDay()
        guard hasUnlimited || UserDefaults.standard.integer(forKey: jokeCountKey) < dailyLimit else {
            showUpgradeAlert = true
            return
        }

        let item: Joke
        switch laughKind {
        case .jokes:
            item = NoRepeatDeck.next(from: CalmContent.jokes, key: "Relax.seenJokes", after: current,
                                     servingFirst: CalmContent.featuredJokeCount)
        case .riddles:
            item = NoRepeatDeck.next(from: CalmContent.riddles, key: "Relax.seenRiddles", after: current)
        }
        current = item
        showAnswer = false

        if !hasUnlimited {
            UserDefaults.standard.set(UserDefaults.standard.integer(forKey: jokeCountKey) + 1, forKey: jokeCountKey)
            UserDefaults.standard.set(Date(), forKey: lastUsedDateKey)
        }
    }

    private func resetIfNewDay() {
        guard let lastUsed = UserDefaults.standard.object(forKey: lastUsedDateKey) as? Date else { return }
        if !Calendar.current.isDateInToday(lastUsed) {
            UserDefaults.standard.set(0, forKey: jokeCountKey)
        }
    }
}

#Preview {
    SOSRelaxView()
}
