//
//  TravelChecklistView.swift
//  SOS Light
//
//  "Before You Travel": a short checklist to finish at home, before a trip
//  to somewhere unfamiliar. The first group sets up the app's own tools;
//  three of those items tick themselves once the tool has something saved.
//  The embassy, insurance and bank items tick themselves when that number
//  is saved in Trip Numbers, and can also be ticked by hand by someone who
//  keeps them elsewhere. Everything else is ticked by hand.
//
//  General preparation, drawn from government travel advice (keep copies
//  of documents, know your embassy, leave your itinerary with someone).
//  Nothing here is medical advice.
//
//  Ticks are stored only on this iPhone.
//

import SwiftUI
import UIKit
import Combine

// MARK: - Items

struct TravelCheckItem: Identifiable {
    /// One of the app's own tools, opened from the item.
    enum Tool {
        case stay
        case numbers
        case contacts
        case medical
        /// Trip Numbers. Saving a number of this kind ticks the item.
        case tripNumber(TripNumber.Kind)
    }

    let id: String
    let title: String
    let text: String
    var tool: Tool? = nil
}

struct TravelCheckGroup: Identifiable {
    let title: String
    let items: [TravelCheckItem]
    var id: String { title }
}

enum TravelChecklist {
    static let title = "Before You Travel"
    static let icon = "checklist"

    static let groups: [TravelCheckGroup] = [
        TravelCheckGroup(title: "In SOS Light", items: [
            TravelCheckItem(
                id: "stay",
                title: "Save where you're staying",
                text: "Your hotel's name and address, written the way locals write it, to show a taxi driver if you get lost.",
                tool: .stay
            ),
            TravelCheckItem(
                id: numbersID,
                title: "Set the country you're visiting",
                text: "Call for Help then shows that country's emergency numbers.",
                tool: .numbers
            ),
            TravelCheckItem(
                id: "contacts",
                title: "Add emergency contacts",
                text: "The people Send My Location texts. Numbers saved with a country code, such as +44, work from any country.",
                tool: .contacts
            ),
            TravelCheckItem(
                id: "medical",
                title: "Fill in your medical info",
                text: "Allergies, medicines, conditions and the languages you speak, on a card helpers can read.",
                tool: .medical
            )
        ]),
        TravelCheckGroup(title: "On your phone", items: [
            TravelCheckItem(
                id: "map",
                title: "Download an offline map",
                text: "In your maps app, save the area around where you're staying. GPS works without mobile data; the map needs downloading first."
            ),
            TravelCheckItem(
                id: "roaming",
                title: "Sort out roaming or a local SIM",
                text: "Check what calls, texts and data cost abroad, or arrange a local SIM or eSIM before you go."
            ),
            TravelCheckItem(
                id: "findmy",
                title: "Turn on Find My iPhone",
                text: "In Settings, under your name. If the phone is lost or stolen, you can lock or locate it from iCloud.com/find."
            ),
            TravelCheckItem(
                id: "power",
                title: "Pack a power bank and cable",
                text: "Your phone is your map, your torch and your way to call for help. Keep it charged."
            )
        ]),
        TravelCheckGroup(title: "Documents and money", items: [
            TravelCheckItem(
                id: "copies",
                title: "Copy your passport",
                text: "Keep a photo or photocopy of the photo page, apart from the passport itself."
            ),
            TravelCheckItem(
                id: "bank",
                title: "Save the number to block your cards",
                text: "Your bank's line for a lost or stolen card, to call from abroad. Keep it apart from the cards themselves.",
                tool: .tripNumber(.bank)
            ),
            TravelCheckItem(
                id: "embassy",
                title: "Find your embassy's contact details",
                text: "Note the address and phone number of your country's embassy or consulate where you're going.",
                tool: .tripNumber(.embassy)
            ),
            TravelCheckItem(
                id: "insurance",
                title: "Save your travel insurance details",
                text: "Your policy number and the insurer's 24-hour emergency phone number.",
                tool: .tripNumber(.insurance)
            ),
            TravelCheckItem(
                id: "cash",
                title: "Split your money",
                text: "Keep a spare card and a little local cash somewhere other than your wallet."
            ),
            TravelCheckItem(
                id: "itinerary",
                title: "Leave your itinerary with someone",
                text: "Flights, where you're staying and how often you'll be in touch. For a day out, send a Trip Plan from the SOS screen."
            )
        ])
    ]

    static let numbersID = "numbers"
    static let items: [TravelCheckItem] = groups.flatMap(\.items)

    /// Search only, as for guide topics. Never shown.
    private static let keywords = [
        "checklist", "prepare", "preparation", "packing", "holiday", "vacation",
        "abroad", "tourist", "trip", "plan", "esim", "consulate"
    ]

    /// True if the word appears in the checklist's title, items or keywords,
    /// so the Survival Guide's search finds it like a topic.
    static func matches(_ word: String) -> Bool {
        ([title] + keywords + items.flatMap { [$0.title, $0.text] })
            .contains { $0.localizedCaseInsensitiveContains(word) }
    }
}

// MARK: - Store

final class TravelChecklistStore: ObservableObject {
    static let shared = TravelChecklistStore()
    private static let defaultsKey = "TravelChecklist.ticked.v1"

    /// Items ticked by hand.
    @Published private(set) var ticked: Set<String> {
        didSet { UserDefaults.standard.set(Array(ticked), forKey: Self.defaultsKey) }
    }

    private var watching: [AnyCancellable] = []

    private init() {
        ticked = Set(UserDefaults.standard.stringArray(forKey: Self.defaultsKey) ?? [])
        // Some items follow other stores. Pass their changes on, so anything
        // showing the progress count redraws.
        let changed: () -> Void = { [weak self] in self?.objectWillChange.send() }
        watching = [
            StayInfoStore.shared.objectWillChange.sink { _ in changed() },
            EmergencyContactsStore.shared.objectWillChange.sink { _ in changed() },
            ResponderInfoStore.shared.objectWillChange.sink { _ in changed() },
            TripNumbersStore.shared.objectWillChange.sink { _ in changed() }
        ]
    }

    /// False for the items that tick themselves.
    func isManual(_ item: TravelCheckItem) -> Bool {
        switch item.tool {
        case .stay, .contacts, .medical: return false
        // By hand until the number is saved in Trip Numbers; from then on
        // the saved number is the tick.
        case .tripNumber(let kind): return !TripNumbersStore.shared.hasNumber(kind)
        case .numbers, .none: return true
        }
    }

    func isDone(_ item: TravelCheckItem) -> Bool {
        switch item.tool {
        // A saved spot alone doesn't count: the item is about a name and
        // address to show a driver.
        case .stay: return !StayInfoStore.shared.info.hasNoText
        case .contacts: return !EmergencyContactsStore.shared.contacts.isEmpty
        case .medical: return !ResponderInfoStore.shared.info.isEmpty
        case .tripNumber(let kind): return TripNumbersStore.shared.hasNumber(kind) || ticked.contains(item.id)
        case .numbers, .none: return ticked.contains(item.id)
        }
    }

    var doneCount: Int { TravelChecklist.items.filter(isDone).count }
    var total: Int { TravelChecklist.items.count }
    var progressText: String { "\(doneCount) of \(total)" }

    func toggle(_ item: TravelCheckItem) {
        guard isManual(item) else { return }
        if ticked.contains(item.id) {
            ticked.remove(item.id)
        } else {
            ticked.insert(item.id)
        }
    }

    func tick(_ id: String) {
        ticked.insert(id)
    }

    /// For the next trip. Only the hand-made ticks; saved details stay.
    func reset() {
        ticked = []
    }
}

// MARK: - Checklist

/// Pushed inside a NavigationView (the Survival Guide's or Settings').
struct TravelChecklistView: View {
    @CurrentTheme private var theme
    @ObservedObject private var store = TravelChecklistStore.shared
    @ObservedObject private var contacts = EmergencyContactsStore.shared

    @State private var region: String? = EmergencyNumbers.currentRegion
    @State private var showStay = false
    @State private var showMedical = false
    @State private var showCountries = false
    @State private var showContacts = false
    @State private var showTripNumbers = false
    @State private var confirmReset = false

    var body: some View {
        ZStack {
            theme.backgroundView

            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    progress

                    ForEach(TravelChecklist.groups) { group in
                        VStack(alignment: .leading, spacing: 10) {
                            Text(theme.label(group.title))
                                .font(theme.isModern ? .title3.bold() : .caption.bold())
                                .tracking(theme.isModern ? 0 : 1)
                                .foregroundColor(theme.isModern ? theme.textPrimary : theme.textSecondary)

                            VStack(spacing: 0) {
                                ForEach(Array(group.items.enumerated()), id: \.element.id) { index, item in
                                    if index > 0 { divider }
                                    row(item)
                                }
                            }
                            .background(theme.surface)
                            .overlay(RoundedRectangle(cornerRadius: theme.cardRadius).stroke(theme.border, lineWidth: 1))
                            .cornerRadius(theme.cardRadius)
                        }
                    }

                    if !store.ticked.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Button(action: { confirmReset = true }) {
                                Label("Start a New Trip", systemImage: "arrow.counterclockwise")
                            }
                            .buttonStyle(ThemedSecondaryButtonStyle(theme: theme))
                            .confirmationDialog("Clear the ticks you made by hand?", isPresented: $confirmReset, titleVisibility: .visible) {
                                Button("Clear Ticks", role: .destructive) { store.reset() }
                                Button("Cancel", role: .cancel) {}
                            }

                            Text("Your saved place, contacts, trip numbers and medical info are kept. Update Where I'm Staying and Trip Numbers for the new trip.")
                                .font(.footnote)
                                .foregroundColor(theme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    Text("Ticks are saved only on this iPhone.")
                        .font(.footnote)
                        .foregroundColor(theme.textSecondary)
                        .frame(maxWidth: .infinity)
                }
                .padding()
            }
        }
        .navigationTitle(TravelChecklist.title)
        .navigationBarTitleDisplayMode(.inline)
        // Emergency contacts and Trip Numbers are pages, not sheets: pushed
        // on the same stack.
        .background(
            NavigationLink(destination: EmergencyContactsSettingsView(), isActive: $showContacts) { EmptyView() }
                .hidden()
        )
        .background(
            NavigationLink(destination: TripNumbersView(), isActive: $showTripNumbers) { EmptyView() }
                .hidden()
        )
        .background(EmptyView().sheet(isPresented: $showCountries) {
            CountryPickerView(selection: $region, isPresented: $showCountries)
        })
        .background(EmptyView().fullScreenCover(isPresented: $showStay) { StayCardView(isPresented: $showStay) })
        .background(EmptyView().fullScreenCover(isPresented: $showMedical) { ResponderCardView(isPresented: $showMedical) })
        // Choosing a country here is the point of that item, so tick it.
        .onChange(of: region) { newValue in
            EmergencyNumbers.currentRegion = newValue
            store.tick(TravelChecklist.numbersID)
        }
    }

    // MARK: Progress

    private var progress: some View {
        let done = store.doneCount
        let total = store.total
        return VStack(alignment: .leading, spacing: 10) {
            Text("A few things to finish at home, before a trip to somewhere unfamiliar.")
                .font(.subheadline)
                .foregroundColor(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(done == total ? "All \(total) done. Have a safe trip." : "\(done) of \(total) done")
                .font(.headline)
                .foregroundColor(theme.textPrimary)
            ProgressView(value: Double(done), total: Double(total))
                .tint(theme.accent)
                .accessibilityHidden(true)
        }
    }

    // MARK: Rows

    private func row(_ item: TravelCheckItem) -> some View {
        let done = store.isDone(item)
        return VStack(alignment: .leading, spacing: 10) {
            // Hand-ticked items toggle; the ones that tick themselves open
            // their tool instead.
            Button(action: { tap(item) }) {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: done ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 24, weight: .regular))
                        .foregroundColor(done ? theme.accent : theme.textSecondary)
                        .frame(width: 28)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.title)
                            .font(.headline)
                            .foregroundColor(theme.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(item.text)
                            .font(.subheadline)
                            .foregroundColor(theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(done ? "Done" : "Not done")

            if let tool = item.tool {
                Button(action: { open(tool) }) {
                    HStack(spacing: 8) {
                        Image(systemName: toolIcon(tool))
                            .foregroundColor(theme.accent)
                        Text(toolLabel(tool))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        Image(systemName: "chevron.right")
                            .font(.caption.bold())
                            .foregroundColor(theme.textSecondary)
                    }
                    .font(.subheadline.bold())
                    .foregroundColor(theme.textPrimary)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 40)
                    .background(theme.elevated)
                    .clipShape(Capsule())
                }
                .padding(.leading, 40)
            }
        }
        .padding(14)
    }

    private var divider: some View {
        Rectangle()
            .fill(theme.isModern ? theme.elevated : Color.white.opacity(0.12))
            .frame(height: 1)
            .padding(.leading, 54)
    }

    private func toolIcon(_ tool: TravelCheckItem.Tool) -> String {
        switch tool {
        case .stay: return "bed.double.fill"
        case .numbers: return "phone.fill"
        case .contacts: return "person.2.fill"
        case .medical: return "staroflife.fill"
        case .tripNumber: return TripNumbers.icon
        }
    }

    private func toolLabel(_ tool: TravelCheckItem.Tool) -> String {
        switch tool {
        case .stay:
            return "Where I'm Staying"
        case .numbers:
            return "Country: " + (region.map(EmergencyNumbers.countryName) ?? "Other country")
        case .contacts:
            let count = contacts.contacts.count
            return count == 0 ? "Add Emergency Contacts" : "Emergency Contacts (\(count))"
        case .medical:
            return "Medical Info"
        case .tripNumber(let kind):
            return TripNumbersStore.shared.hasNumber(kind) ? "Saved in Trip Numbers" : "Add to Trip Numbers"
        }
    }

    // MARK: Actions

    private func tap(_ item: TravelCheckItem) {
        if store.isManual(item) {
            store.toggle(item)
            UISelectionFeedbackGenerator().selectionChanged()
        } else if let tool = item.tool {
            open(tool)
        }
    }

    private func open(_ tool: TravelCheckItem.Tool) {
        switch tool {
        case .stay: showStay = true
        case .numbers: showCountries = true
        case .contacts: showContacts = true
        case .medical: showMedical = true
        case .tripNumber: showTripNumbers = true
        }
    }
}
