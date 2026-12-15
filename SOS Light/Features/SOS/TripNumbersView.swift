//
//  TripNumbersView.swift
//  SOS Light
//
//  "Trip Numbers": the phone numbers a traveller wants when something goes
//  wrong and rarely has to hand: their embassy, their travel insurer (with
//  the policy number), their bank's lost-card line and someone local. One
//  place, with tap to call.
//
//  Stored only on this iPhone. It leaves the app only when the user taps
//  Call or copies a note. This is a list of phone numbers and short notes:
//  not a place for card numbers, PINs or passwords, and the page says so.
//

import SwiftUI
import UIKit

// MARK: - Model & store

struct TripNumber: Codable, Identifiable, Equatable {
    enum Kind: String, Codable, CaseIterable, Identifiable {
        case embassy
        case insurance
        case bank
        case local
        case other

        var id: String { rawValue }

        /// A kind this version doesn't know is kept as "other", so one
        /// unfamiliar entry can't stop the whole list from loading.
        init(from decoder: Decoder) throws {
            let raw = try decoder.singleValueContainer().decode(String.self)
            self = Kind(rawValue: raw) ?? .other
        }

        var title: String {
            switch self {
            case .embassy: return String(localized: "Embassy or consulate")
            case .insurance: return String(localized: "Travel insurance")
            case .bank: return String(localized: "Bank, for a lost card")
            case .local: return String(localized: "Local contact")
            case .other: return String(localized: "Other number")
            }
        }

        var icon: String {
            switch self {
            case .embassy: return "building.columns.fill"
            case .insurance: return "cross.case.fill"
            case .bank: return "creditcard.fill"
            case .local: return "person.fill"
            case .other: return "phone.fill"
            }
        }

        /// Why it is worth saving, shown before one has been added.
        var hint: String {
            switch self {
            case .embassy: return String(localized: "The phone number and address of your country's embassy where you're going.")
            case .insurance: return String(localized: "The insurer's 24-hour emergency line and your policy number.")
            case .bank: return String(localized: "The line to call from abroad to block a lost or stolen card.")
            case .local: return String(localized: "Your host, guide or driver, or a friend who lives there.")
            case .other: return String(localized: "An airline, tour operator, car hire desk or anyone else.")
            }
        }

        var namePrompt: String {
            switch self {
            case .embassy: return String(localized: "Embassy or consulate")
            case .insurance: return String(localized: "Insurer's name")
            case .bank: return String(localized: "Bank or card name")
            case .local, .other: return String(localized: "Name")
            }
        }

        var phonePrompt: String {
            switch self {
            case .insurance: return String(localized: "24-hour emergency line")
            case .bank: return String(localized: "Lost-card line")
            case .embassy, .local, .other: return String(localized: "Phone number")
            }
        }

        var phoneFooter: String {
            switch self {
            case .insurance, .bank:
                return String(localized: "Use the line for calls from abroad if there is one. Include the country code, such as +44.")
            case .embassy, .local, .other:
                return String(localized: "Include the country code, such as +44, so the call works from any country.")
            }
        }

        var noteHeader: String {
            switch self {
            case .embassy: return String(localized: "Address")
            case .insurance: return String(localized: "Policy number")
            case .bank, .local, .other: return String(localized: "Note (optional)")
            }
        }

        var notePrompt: String {
            switch self {
            case .embassy: return String(localized: "Street address")
            case .insurance: return String(localized: "Policy number")
            case .bank: return String(localized: "Which card it is for")
            case .local: return String(localized: "Who they are")
            case .other: return String(localized: "Anything to remember")
            }
        }

        var noteFooter: String {
            switch self {
            case .bank: return String(localized: "Don't save card numbers, PINs or passwords here.")
            case .embassy, .insurance, .local, .other: return String(localized: "Saved only on this iPhone.")
            }
        }

        /// Said before the note on the card, where the note alone would
        /// not explain itself.
        var notePrefix: String? {
            switch self {
            case .insurance: return String(localized: "Policy number")
            case .embassy, .bank, .local, .other: return nil
            }
        }

        /// What the copy button copies, for VoiceOver.
        var noteName: String {
            switch self {
            case .embassy: return String(localized: "address")
            case .insurance: return String(localized: "policy number")
            case .bank, .local, .other: return String(localized: "note")
            }
        }
    }

    var id = UUID()
    var kind: Kind
    var name = ""
    var phone = ""
    var note = ""

    var isBlank: Bool {
        [name, phone, note].allSatisfy { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    /// Digits and a leading plus only, for the phone app.
    var dialable: String { phone.filter { $0.isNumber || $0 == "+" } }

    /// The same entry with stray spaces and blank lines trimmed off.
    var tidied: TripNumber {
        var copy = self
        copy.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        copy.phone = phone.trimmingCharacters(in: .whitespacesAndNewlines)
        copy.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        return copy
    }
}

final class TripNumbersStore: ObservableObject {
    static let shared = TripNumbersStore()
    private static let defaultsKey = "TripNumbers.v1"

    @Published private(set) var numbers: [TripNumber] {
        didSet { persist() }
    }

    private init() {
        if let data = UserDefaults.standard.data(forKey: Self.defaultsKey),
           let saved = try? JSONDecoder().decode([TripNumber].self, from: data) {
            numbers = saved
        } else {
            numbers = []
        }
    }

    /// Embassy first, then insurer, bank, local and other; within a kind,
    /// in the order they were added.
    var sorted: [TripNumber] {
        TripNumber.Kind.allCases.flatMap { kind in numbers.filter { $0.kind == kind } }
    }

    func has(_ kind: TripNumber.Kind) -> Bool {
        numbers.contains { $0.kind == kind }
    }

    /// An entry of this kind that can actually be called. What the Before
    /// You Travel checklist counts as done.
    func hasNumber(_ kind: TripNumber.Kind) -> Bool {
        numbers.contains { $0.kind == kind && !$0.dialable.isEmpty }
    }

    /// Adds a new entry, or replaces the one being edited.
    func save(_ number: TripNumber) {
        let tidy = number.tidied
        guard !tidy.isBlank else { return }
        if let index = numbers.firstIndex(where: { $0.id == tidy.id }) {
            numbers[index] = tidy
        } else {
            numbers.append(tidy)
        }
    }

    func remove(_ number: TripNumber) {
        numbers.removeAll { $0.id == number.id }
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(numbers) {
            UserDefaults.standard.set(data, forKey: Self.defaultsKey)
        }
    }
}

enum TripNumbers {
    static let title = String(localized: "Trip Numbers")
    static let icon = "phone.circle.fill"

    /// The kinds suggested until one of each is saved.
    static let suggested: [TripNumber.Kind] = [.embassy, .insurance, .bank, .local]

    /// Search only, as for guide topics. Never shown.
    private static let keywords = [
        "embassy", "consulate", "insurance", "insurer", "policy", "claim", "bank",
        "card", "block", "freeze", "phone", "numbers", "contact", "call", "host",
        "airline", "passport", "stolen", "wallet"
    ]

    /// True if the word appears in the title, the kinds or the keywords, so
    /// the Survival Guide's search finds Trip Numbers like a topic.
    static func matches(_ word: String) -> Bool {
        ([title] + keywords + TripNumber.Kind.allCases.flatMap { [$0.title, $0.hint] })
            .contains { $0.localizedCaseInsensitiveContains(word) }
    }
}

// MARK: - Page

/// Pushed inside a NavigationView (the Survival Guide's or Settings').
struct TripNumbersView: View {
    @CurrentTheme private var theme
    @ObservedObject private var store = TripNumbersStore.shared
    @State private var draft: TripNumber?
    @State private var copiedID: UUID?

    private var missing: [TripNumber.Kind] {
        TripNumbers.suggested.filter { !store.has($0) }
    }

    var body: some View {
        ZStack {
            theme.backgroundView

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Text("The numbers you'd want if something went wrong on a trip, in one place. Saved only on this iPhone.")
                        .font(.subheadline)
                        .foregroundColor(theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    if !store.numbers.isEmpty {
                        VStack(spacing: 12) {
                            ForEach(store.sorted) { number in
                                card(number)
                            }
                        }
                    }

                    if !missing.isEmpty {
                        suggestions
                    }

                    Button(action: { draft = TripNumber(kind: .other) }) {
                        Label("Add Another Number", systemImage: "plus")
                    }
                    .buttonStyle(ThemedSecondaryButtonStyle(theme: theme))

                    tips
                }
                .padding()
            }
        }
        .navigationTitle(TripNumbers.title)
        .navigationBarTitleDisplayMode(.inline)
        // Presented from out here, not from the buttons, so no text colour
        // set on the page carries into the sheet.
        .background(EmptyView().sheet(item: $draft) { number in
            TripNumberEditor(
                number: number,
                isNew: !store.numbers.contains { $0.id == number.id },
                onSave: { store.save($0) },
                onRemove: { store.remove(number) }
            )
        })
    }

    // MARK: Saved numbers

    private func card(_ number: TripNumber) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: number.kind.icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(theme.accent)
                    .frame(width: 26)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 4) {
                    Text(theme.label(number.kind.title))
                        .font(.caption.bold())
                        .tracking(theme.isModern ? 0 : 1)
                        .foregroundColor(theme.textSecondary)
                    if !number.name.isEmpty {
                        Text(number.name)
                            .font(.headline)
                            .foregroundColor(theme.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    // Large enough to read out or dial from another phone.
                    if !number.phone.isEmpty {
                        Text(number.phone)
                            .font(.title2.bold())
                            .foregroundColor(theme.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                            .textSelection(.enabled)
                    }
                    if !number.note.isEmpty {
                        note(number)
                    }
                }
                Spacer(minLength: 0)
            }

            HStack(spacing: 10) {
                if !number.dialable.isEmpty {
                    Button(action: { EmergencyNumbers.call(number.dialable) }) {
                        Label("Call", systemImage: "phone.fill")
                    }
                    .buttonStyle(ThemedPrimaryButtonStyle(theme: theme))
                    .accessibilityLabel("Call \(number.name.isEmpty ? number.kind.title : number.name)")
                }
                Button(action: { draft = number }) {
                    Label("Edit", systemImage: "pencil")
                }
                .buttonStyle(ThemedSecondaryButtonStyle(theme: theme))
                .accessibilityLabel("Edit \(number.name.isEmpty ? number.kind.title : number.name)")
            }
        }
        .themedCard(theme, padding: 14)
    }

    // The address or policy number, with a button to copy it for a maps
    // app or a claim form.
    private func note(_ number: TripNumber) -> some View {
        let copied = copiedID == number.id
        return HStack(alignment: .center, spacing: 6) {
            VStack(alignment: .leading, spacing: 1) {
                if let prefix = number.kind.notePrefix {
                    Text(prefix)
                        .font(.caption)
                        .foregroundColor(theme.textSecondary)
                }
                Text(number.note)
                    .font(.body)
                    .foregroundColor(theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }
            Spacer(minLength: 0)
            Button(action: { copy(number) }) {
                Image(systemName: copied ? "checkmark" : "doc.on.doc")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(theme.textSecondary)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(copied ? String(localized: "Copied") : String(localized: "Copy \(number.kind.noteName)"))
        }
        .padding(.top, 2)
    }

    // MARK: Suggestions

    private var suggestions: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(theme.label(store.numbers.isEmpty ? String(localized: "Worth saving") : String(localized: "Still worth saving")))
                .font(theme.isModern ? .title3.bold() : .caption.bold())
                .tracking(theme.isModern ? 0 : 1)
                .foregroundColor(theme.isModern ? theme.textPrimary : theme.textSecondary)

            VStack(spacing: 0) {
                ForEach(Array(missing.enumerated()), id: \.element) { index, kind in
                    if index > 0 {
                        Rectangle()
                            .fill(theme.isModern ? theme.elevated : Color.white.opacity(0.12))
                            .frame(height: 1)
                            .padding(.leading, 52)
                    }
                    Button(action: { draft = TripNumber(kind: kind) }) {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: kind.icon)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(theme.accent)
                                .frame(width: 26)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(kind.title)
                                    .font(.headline)
                                    .foregroundColor(theme.textPrimary)
                                Text(kind.hint)
                                    .font(.subheadline)
                                    .foregroundColor(theme.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .multilineTextAlignment(.leading)
                            Spacer(minLength: 8)
                            Image(systemName: "plus.circle.fill")
                                .font(.title3)
                                .foregroundColor(theme.accent)
                        }
                        .padding(14)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Add \(kind.title)")
                    .accessibilityHint(kind.hint)
                }
            }
            .tactileWell(.idle(theme), radius: theme.cardRadius)
        }
    }

    // MARK: Tips

    private var tips: some View {
        VStack(alignment: .leading, spacing: 12) {
            tip("globe", String(localized: "Save each number with its country code, such as +44. Banks and insurers often have a separate line for calls from abroad: save that one."))
            tip("doc.text", String(localized: "Keep a paper copy too. If your phone is the thing that is lost or stolen, you'll need these numbers without it."))
            tip("lock.fill", String(localized: "Phone numbers and reference numbers only. Don't save card numbers, PINs or passwords here."))
        }
        .themedCard(theme, padding: 14)
    }

    private func tip(_ icon: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(theme.textSecondary)
                .frame(width: 26)
                .accessibilityHidden(true)
            Text(text)
                .font(.subheadline)
                .foregroundColor(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Actions

    private func copy(_ number: TripNumber) {
        UIPasteboard.general.string = number.note
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        copiedID = number.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            if copiedID == number.id { copiedID = nil }
        }
    }
}

// MARK: - Editor

private struct TripNumberEditor: View {
    @CurrentTheme private var theme
    @State var number: TripNumber
    let isNew: Bool
    let onSave: (TripNumber) -> Void
    let onRemove: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var confirmRemove = false

    var body: some View {
        NavigationView {
            Form {
                Group {
                    Section {
                        HStack {
                            Text("Type")
                            Spacer()
                            Picker("Type", selection: $number.kind) {
                                ForEach(TripNumber.Kind.allCases) { kind in
                                    Text(kind.title).tag(kind)
                                }
                            }
                            .pickerStyle(.menu)
                            .labelsHidden()
                        }
                    }
                    Section(header: Text("Name")) {
                        TextField(number.kind.namePrompt, text: $number.name)
                            .disableAutocorrection(true)
                    }
                    Section(header: Text("Phone"), footer: Text(number.kind.phoneFooter)) {
                        TextField(number.kind.phonePrompt, text: $number.phone)
                            .keyboardType(.phonePad)
                            .textContentType(.telephoneNumber)
                    }
                    Section(header: Text(number.kind.noteHeader), footer: Text(number.kind.noteFooter)) {
                        // An address runs over several lines; the rest are short.
                        if number.kind == .embassy {
                            TextEditor(text: $number.note)
                                .disableAutocorrection(true)
                                .frame(minHeight: 70)
                        } else {
                            TextField(number.kind.notePrompt, text: $number.note)
                                .disableAutocorrection(true)
                        }
                    }
                    if !isNew {
                        Section {
                            Button("Remove This Number", role: .destructive) { confirmRemove = true }
                        }
                    }
                }
                .themedRows(theme)
            }
            .themedList(theme)
            .navigationTitle(isNew ? String(localized: "Add Number") : String(localized: "Edit Number"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(number)
                        dismiss()
                    }
                    .disabled(number.isBlank)
                }
            }
            .confirmationDialog("Remove this number?", isPresented: $confirmRemove, titleVisibility: .visible) {
                Button("Remove", role: .destructive) {
                    onRemove()
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            }
        }
        .navigationViewStyle(.stack)
    }
}
