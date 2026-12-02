import SwiftUI

// SOS Relax — "Calm while you wait".
// Everything here works offline and is light on battery: guided breathing,
// built-in jokes and riddles, and practical steps for waiting to be found.
// In a likely emergency (SOS used recently, or battery low) there is no
// daily limit and no subscribe prompt.
struct SOSRelaxView: View {
    private enum Section: String, CaseIterable, Identifiable {
        case breathe = "Breathe"
        case laugh = "Laugh"
        case wait = "While You Wait"
        var id: String { rawValue }
    }

    private enum LaughKind: String, CaseIterable, Identifiable {
        case jokes = "Jokes"
        case riddles = "Riddles"
        var id: String { rawValue }
    }

    @State private var section: Section = .laugh
    @State private var laughKind: LaughKind = .jokes
    @State private var current: Joke?
    @State private var showAnswer = false
    @State private var jokeDeck: [Joke] = []
    @State private var riddleDeck: [Joke] = []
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
        ZStack {
            LinearGradient(
                colors: [Color.black, Color(white: 0.08)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    VStack(spacing: 4) {
                        Text("SOS RELAX")
                            .font(.system(size: 34, weight: .black, design: .rounded))
                            .tracking(2)
                            .foregroundColor(.white)
                        Text("Calm while you wait · works offline")
                            .font(.footnote)
                            .foregroundColor(.white.opacity(0.65))
                    }

                    if let percent = battery.percentText, battery.shouldSuggestLowPower {
                        Label("Battery \(percent). Lock your screen when you can, to save power for signalling.", systemImage: "battery.25")
                            .font(.footnote.bold())
                            .foregroundColor(.black)
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.white)
                            .cornerRadius(10)
                    }

                    Picker("Section", selection: $section) {
                        ForEach(Section.allCases) { item in
                            Text(item.rawValue).tag(item)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .colorScheme(.dark)

                    switch section {
                    case .breathe:
                        BreathingView()
                    case .laugh:
                        laughSection
                    case .wait:
                        waitingSection
                    }

                    footer
                }
                .padding(.horizontal, 18)
                .padding(.vertical)
            }
        }
        .sheet(isPresented: $showingSheet) {
            SOSRelaxSubscriptionView(isPresented: $showingSheet)
        }
        .alert(isPresented: $showUpgradeAlert) {
            Alert(
                title: Text("Daily Limit Reached"),
                message: Text("Free: 3 jokes or riddles per day. Breathing and the waiting guide are always free. Subscribe for unlimited jokes."),
                primaryButton: .default(Text("Subscribe")) {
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

    // MARK: Laugh

    private var laughSection: some View {
        VStack(spacing: 14) {
            Picker("Kind", selection: $laughKind) {
                ForEach(LaughKind.allCases) { kind in
                    Text(kind.rawValue).tag(kind)
                }
            }
            .pickerStyle(SegmentedPickerStyle())
            .colorScheme(.dark)
            .frame(maxWidth: 240)
            .onChange(of: laughKind) { _ in
                current = nil
                showAnswer = false
            }

            VStack(spacing: 12) {
                if let current {
                    Text(current.setup)
                        .font(.title3.weight(.semibold))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)

                    if showAnswer {
                        Text(current.punchline)
                            .font(.body.bold())
                            .foregroundColor(.white.opacity(0.86))
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        Button(laughKind == .riddles ? "Show Answer" : "Show Punchline") {
                            showAnswer = true
                        }
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.white)
                        .foregroundColor(.black)
                        .cornerRadius(12)
                    }
                } else {
                    Text(laughKind == .riddles
                         ? "Tap below for a riddle to think about."
                         : "Tap below for a light-hearted joke.")
                        .foregroundColor(.white.opacity(0.86))
                        .multilineTextAlignment(.center)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, minHeight: 140)
            .background(Color.white.opacity(0.06))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.white.opacity(0.25), lineWidth: 1)
            )
            .cornerRadius(16)

            Button(laughKind == .riddles ? "Give Me a Riddle" : "Tell Me a Joke") {
                nextItem()
            }
            .font(.system(size: 20, weight: .bold, design: .rounded))
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.white)
            .foregroundColor(.black)
            .cornerRadius(14)

            if let remaining = remainingFreeToday {
                Text("\(remaining) free left today")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.55))
            }
        }
    }

    // MARK: While you wait

    private var waitingSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(Array(CalmContent.waitingSteps.enumerated()), id: \.offset) { _, step in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: step.icon)
                        .font(.system(size: 18, weight: .semibold))
                        .frame(width: 28)
                        .foregroundColor(.white)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(step.title)
                            .font(.headline)
                            .foregroundColor(.white)
                        Text(step.detail)
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.8))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("FEELING PANICKY? TRY 5-4-3-2-1")
                    .font(.caption.bold())
                    .tracking(1)
                    .foregroundColor(.white.opacity(0.6))
                Text(CalmContent.groundingSteps[groundingStep])
                    .font(.title3.weight(.semibold))
                    .foregroundColor(.white)
                    .fixedSize(horizontal: false, vertical: true)
                Button(groundingStep < CalmContent.groundingSteps.count - 1 ? "Next" : "Start Again") {
                    groundingStep = (groundingStep + 1) % CalmContent.groundingSteps.count
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                }
                .font(.subheadline.bold())
                .foregroundColor(.black)
                .padding(.horizontal, 18)
                .padding(.vertical, 8)
                .background(Color.white)
                .clipShape(Capsule())
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white.opacity(0.06))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.white.opacity(0.25), lineWidth: 1)
            )
            .cornerRadius(12)

            Button(action: { showGuide = true }) {
                Label("Open Survival & First Aid Guide", systemImage: "book")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.white)
                    .foregroundColor(.black)
                    .cornerRadius(12)
            }
            .sheet(isPresented: $showGuide) {
                SurvivalGuideView(isPresented: $showGuide)
            }
        }
        .padding()
        .background(Color.white.opacity(0.04))
        .cornerRadius(16)
    }

    // MARK: Footer

    @ViewBuilder
    private var footer: some View {
        if subscriptionManager.isSubscribed {
            Text("You are recognized as an SOS Light Supporter. Thank you.")
                .foregroundColor(.white.opacity(0.9))
                .font(.footnote)
                .multilineTextAlignment(.center)
        }

        // No sales pitch for someone who may be waiting for rescue.
        if !isEmergency {
            Button(action: {
                showingSheet = true
            }) {
                Text("Love SOS Light?")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.white.opacity(0.8), lineWidth: 1.5)
                    )
                    .padding(.bottom, 10)
            }
        }
    }

    // MARK: Logic

    private var hasUnlimited: Bool {
        subscriptionManager.isSubscribed || isEmergency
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
            if jokeDeck.isEmpty { jokeDeck = CalmContent.jokes.shuffled() }
            item = jokeDeck.removeLast()
        case .riddles:
            if riddleDeck.isEmpty { riddleDeck = CalmContent.riddles.shuffled() }
            item = riddleDeck.removeLast()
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
