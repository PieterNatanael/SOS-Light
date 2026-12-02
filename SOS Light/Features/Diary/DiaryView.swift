import CoreLocation
import SwiftUI

struct DiaryView: View {
    @CurrentTheme private var theme
    @ObservedObject var dataStore: DataStore
    @StateObject private var locator = OneShotLocationProvider()
    @State private var newText: String = ""
    @State private var selectedPriority: String = "Low"
    @State private var isSaving = false
    @State private var confirmation: String?
    @FocusState private var isEditorFocused: Bool

    /// One-tap entries for when typing is hard: cold hands, low battery, stress.
    private static let quickLogs: [(icon: String, text: String, priority: String)] = [
        ("mappin.and.ellipse", "Stopped here", "Low"),
        ("figure.walk", "Moving on", "Low"),
        ("light.max", "Signalled for help", "Medium"),
        ("binoculars", "Saw or heard rescuers", "High"),
        ("drop", "Found water", "Low"),
        ("bandage", "Someone is hurt", "High")
    ]

    var body: some View {
        ZStack {
            theme.backgroundView

            VStack(spacing: 12) {
                HStack {
                    Text(theme.label("SOS Log"))
                        .font(theme.titleFont(32))
                        .tracking(theme.titleTracking)
                        .foregroundColor(.white)
                    Spacer()
                    SettingsButton(section: .help)
                }

                quickLogRow

                ZStack(alignment: .topLeading) {
                    if newText.isEmpty {
                        Text("What's happening? Your position and battery are added for you.")
                            .foregroundColor(theme.textSecondary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                    }

                    TextEditor(text: $newText)
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .frame(minHeight: 76, maxHeight: 120)
                        .focused($isEditorFocused)
                        .clearTextEditorBackground()
                }
                .background(theme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(theme.border, lineWidth: 1)
                )
                .cornerRadius(12)

                VStack(alignment: .leading, spacing: 6) {
                    Text("How urgent?")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(theme.textSecondary)
                    Picker(selection: $selectedPriority, label: Text("How urgent?")) {
                        ForEach(DiaryFormat.urgencyLevels, id: \.value) { level in
                            Text(level.label).tag(level.value)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .colorScheme(.dark)
                }

                HStack(spacing: 10) {
                    Button(action: {
                        isEditorFocused = false
                        let text = newText.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !text.isEmpty else { return }
                        newText = ""
                        record(text: text, priority: selectedPriority)
                    }) {
                        Text("Save Entry")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(theme.accent)
                            .foregroundColor(theme.onAccent)
                            .cornerRadius(12)
                    }
                    .disabled(!hasText)
                    .opacity(hasText ? 1 : 0.5)

                    Button(action: {
                        dataStore.exportAllEntries()
                    }) {
                        Text("Export All")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .foregroundColor(.white)
                            .background(theme.isModern ? theme.elevated : Color.clear)
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.isModern ? Color.clear : Color.white.opacity(0.8), lineWidth: 1.5))
                            .cornerRadius(12)
                    }
                    .disabled(dataStore.entries.isEmpty)
                    .opacity(dataStore.entries.isEmpty ? 0.5 : 1)
                }

                if locator.isDenied {
                    Text("Location is off for SOS Light, so entries are saved without your position.")
                        .font(.caption)
                        .foregroundColor(theme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                timeline
            }
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        isEditorFocused = false
                    }
                }
            }
            .onTapGesture {
                isEditorFocused = false
            }
            .padding()

            if let confirmation {
                VStack {
                    Spacer()
                    Label(confirmation, systemImage: "checkmark.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(theme.onAccent)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(theme.accent))
                        .padding(.bottom, 24)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .allowsHitTesting(false)
            }
        }
        .onAppear { locator.refresh() }
    }

    /// Something to save: the Save button is dimmed until there is.
    private var hasText: Bool {
        !newText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    // MARK: - Quick log

    private var quickLogRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Self.quickLogs, id: \.text) { item in
                    Button {
                        isEditorFocused = false
                        record(text: item.text, priority: item.priority)
                    } label: {
                        Label(item.text, systemImage: item.icon)
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(theme.elevated))
                    }
                    .disabled(isSaving)
                    .accessibilityHint("Saves a log entry with your position now")
                }
            }
        }
    }

    // MARK: - Timeline

    private var timeline: some View {
        let entries = dataStore.newestFirst
        return List {
            ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                let previous = index + 1 < entries.count ? entries[index + 1] : nil
                EntryRow(entry: entry, previous: previous)
                    .listRowBackground(Color.white.opacity(0.06))
                    .contextMenu {
                        Button {
                            DataStore.share(DiaryFormat.shareText(entry))
                        } label: {
                            Label("Share Entry", systemImage: "square.and.arrow.up")
                        }
                        if let coordinates = DiaryFormat.coordinates(entry) {
                            Button {
                                UIPasteboard.general.string = coordinates
                            } label: {
                                Label("Copy Position", systemImage: "doc.on.doc")
                            }
                        }
                    }
            }
            .onDelete { offsets in
                dataStore.delete(ids: Set(offsets.map { entries[$0].id }))
            }
        }
        .listStyle(.plain)
        .background(Color.clear)
    }

    // MARK: - Saving

    /// Saves an entry with the time, position and battery. Asks for a fresh
    /// position and waits up to 5 seconds for it; if none arrives, the last
    /// known one is used and the entry shows how old it is.
    private func record(text: String, priority: String) {
        isSaving = true
        let requestedAt = Date()
        locator.refresh()
        func hasFreshFix() -> Bool {
            guard let location = locator.location else { return false }
            return location.timestamp > requestedAt.addingTimeInterval(-5)
        }
        if !hasFreshFix(), !locator.isDenied {
            withAnimation { confirmation = "Finding your position…" }
        }
        Task { @MainActor in
            var waited = 0
            while !hasFreshFix(), !locator.isDenied, waited < 10 {
                try? await Task.sleep(nanoseconds: 500_000_000)
                waited += 1
            }
            let battery = LocationMessageBuilder.currentBatteryLevel()
            let entry = DiaryEntry(
                text: text,
                priority: priority,
                location: locator.location,
                batteryPercent: battery >= 0 ? Int((battery * 100).rounded()) : nil
            )
            dataStore.add(entry)
            isSaving = false
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            showConfirmation(entry.latitude == nil ? "Saved, without position" : "Saved with your position")
        }
    }

    private func showConfirmation(_ text: String) {
        withAnimation { confirmation = text }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            withAnimation { if confirmation == text { confirmation = nil } }
        }
    }
}

private struct EntryRow: View {
    @CurrentTheme private var theme
    let entry: DiaryEntry
    let previous: DiaryEntry?

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Circle()
                .fill(priorityColor)
                .frame(width: 10, height: 10)
                .padding(.top, 6)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(DiaryFormat.timestamp(entry.date))
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.white)
                    Spacer()
                    Text(DiaryFormat.urgencyLabel(entry.priority))
                        .font(.caption.weight(.semibold))
                        .foregroundColor(priorityColor)
                }

                Text(entry.text)
                    .font(.body)
                    .foregroundColor(.white.opacity(0.92))

                if let coordinates = DiaryFormat.coordinates(entry) {
                    detail("location.fill", coordinates + (DiaryFormat.staleNote(entry).map { ", \($0)" } ?? ""))
                }
                if let battery = entry.batteryPercent {
                    detail(batteryIcon(battery), "Battery \(battery)%")
                }
                if let previous, let movement = DiaryFormat.movement(from: previous, to: entry) {
                    detail("point.topleft.down.curvedto.point.bottomright.up", movement)
                }
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    private func detail(_ icon: String, _ text: String) -> some View {
        Label(text, systemImage: icon)
            .font(.caption)
            .foregroundColor(theme.textSecondary)
    }

    private var priorityColor: Color {
        switch entry.priority {
        case "High": return .red
        case "Medium": return .orange
        default: return theme.textSecondary
        }
    }

    private func batteryIcon(_ percent: Int) -> String {
        switch percent {
        case ..<15: return "battery.0"
        case ..<40: return "battery.25"
        case ..<65: return "battery.50"
        case ..<90: return "battery.75"
        default: return "battery.100"
        }
    }
}

struct DiaryView_Previews: PreviewProvider {
    static var previews: some View {
        DiaryView(dataStore: DataStore())
    }
}
