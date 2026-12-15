import CoreLocation
import SwiftUI

struct DiaryView: View {
    @Environment(\.deviceIsWide) private var isWide
    @CurrentTheme private var theme
    @ObservedObject var dataStore: DataStore
    @StateObject private var locator = OneShotLocationProvider()
    @State private var newText: String = ""
    @State private var selectedPriority: String = "Low"
    @State private var isSaving = false
    @State private var confirmation: String?
    @FocusState private var isEditorFocused: Bool

    /// One-tap entries for when typing is hard: cold hands, low battery, stress.
    /// `short` is the word on the key; `text` is what's saved.
    private static let quickLogs: [(icon: String, short: String, text: String, priority: String)] = [
        ("mappin.and.ellipse", String(localized: "Stopped"), String(localized: "Stopped here"), "Low"),
        ("figure.walk", String(localized: "Moving on"), String(localized: "Moving on"), "Low"),
        ("light.max", String(localized: "Signalled"), String(localized: "Signalled for help"), "Medium"),
        ("binoculars", String(localized: "Rescuers"), String(localized: "Saw or heard rescuers"), "High"),
        ("drop.fill", String(localized: "Water"), String(localized: "Found water"), "Low"),
        ("bandage.fill", String(localized: "Hurt"), String(localized: "Someone is hurt"), "High")
    ]

    var body: some View {
        GeometryReader { geometry in
            let compact = geometry.size.height < 640
            // A rugged field recorder, the same device as the SOS tab: one-tap
            // keys, a note on dark glass, and the log on an amber display.
            Group {
                if isWide {
                    // Sideways: keys and note on the left, the log on the
                    // right at full height.
                    HStack(alignment: .top, spacing: 22) {
                        VStack(spacing: compact ? 9 : 12) {
                            header
                            if !isEditorFocused {
                                quickLogGrid
                            }
                            noteScreen(compact)
                            urgencyTray
                            saveKey
                            locationOffNote
                            Spacer(minLength: 0)
                        }
                        .frame(maxWidth: .infinity)
                        timeline
                            .frame(maxWidth: .infinity)
                    }
                } else {
                    VStack(spacing: compact ? 9 : 12) {
                        header
                        // While typing, the keyboard needs the room: only the
                        // note, urgency and Save stay.
                        if !isEditorFocused {
                            quickLogGrid
                        }
                        noteScreen(compact)
                        urgencyTray
                        saveKey
                        if !isEditorFocused {
                            locationOffNote
                            timeline
                        } else {
                            Spacer(minLength: 0)
                        }
                    }
                }
            }
            .padding(.horizontal, geometry.size.width < 330 ? 9 : 13)
            .padding(.vertical, compact ? 14 : 18)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(alignment: .bottom) {
                if let confirmation {
                    Label(confirmation, systemImage: "checkmark.circle.fill")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .beaconInk(palette)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(Color.black.opacity(0.9)))
                        .overlay(Capsule().strokeBorder(BeaconColors.ink(palette).opacity(0.4), lineWidth: 1))
                        .padding(.bottom, 28)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .allowsHitTesting(false)
                }
            }
        }
        .animation(.easeInOut(duration: 0.2), value: isEditorFocused)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") {
                    isEditorFocused = false
                }
            }
        }
        .onAppear { locator.refresh() }
    }

    private var palette: TactilePalette { .idle(theme) }

    @ViewBuilder
    private var locationOffNote: some View {
        if locator.isDenied {
            Text("Location is off for SOS Light, so entries are saved without your position.")
                .font(.caption)
                .foregroundColor(palette.label.opacity(0.8))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// Behind the device: a shade darker than the look, as on the SOS tab.
    private var backdrop: Color {
        theme.isModern ? theme.background.darker(0.4) : .black
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 5) {
                BeaconStamp(text: String(localized: "SOS·Log"), size: 15, palette: palette)
                    .accessibilityLabel("SOS Log")
                    .accessibilityAddTraits(.isHeader)
                BeaconStamp(text: entryCountText, size: 10, palette: palette)
                    .opacity(0.8)
            }
            Spacer(minLength: 4)
            Button {
                dataStore.exportAllEntries()
            } label: {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 15, weight: .bold))
            }
            .buttonStyle(palette.capStyle())
            .frame(width: 42, height: 42)
            .padding(.bottom, palette.depth)
            .disabled(dataStore.entries.isEmpty)
            .opacity(dataStore.entries.isEmpty ? 0.45 : 1)
            .accessibilityLabel("Export all entries")
            SettingsButton(section: .help)
        }
        .onTapGesture { isEditorFocused = false }
    }

    private var entryCountText: String {
        let count = dataStore.entries.count
        return count == 1 ? String(localized: "1 entry") : String(localized: "\(count) entries")
    }

    /// Something to save: the Save button is dimmed until there is.
    private var hasText: Bool {
        !newText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    // MARK: - Quick log

    private var quickLogGrid: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 3)
        return LazyVGrid(columns: columns, spacing: 6) {
            ForEach(Self.quickLogs, id: \.text) { item in
                BeaconTrayKey(systemImage: item.icon, title: item.short, palette: palette,
                              height: 50, stacked: true, enabled: !isSaving) {
                    isEditorFocused = false
                    record(text: item.text, priority: item.priority)
                }
                .accessibilityLabel(item.text)
                .accessibilityHint("Saves a log entry with your position now")
            }
        }
        .beaconTray(palette)
    }

    // MARK: - Note

    private func noteScreen(_ compact: Bool) -> some View {
        let glass = RoundedRectangle(cornerRadius: 12, style: .continuous)
        return ZStack(alignment: .topLeading) {
            if newText.isEmpty {
                Text("What's happening? Your position and battery are added for you.")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .beaconInk(palette, dim: true)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .accessibilityHidden(true)
            }
            TextEditor(text: $newText)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundColor(BeaconColors.ink(palette))
                .accentColor(BeaconColors.ink(palette))
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .focused($isEditorFocused)
                .clearTextEditorBackground()
                .accessibilityLabel("Log note")
        }
        .frame(height: compact ? 72 : 92)
        .background(glass.fill(LinearGradient(colors: palette.flat ? [.black, .black]
                                                                   : [Color(white: 0.11), Color(white: 0.03)],
                                              startPoint: .top, endPoint: .bottom)))
        .overlay(glass.strokeBorder(LinearGradient(colors: [Color.black.opacity(0.6), Color.white.opacity(0.18)],
                                                   startPoint: .top, endPoint: .bottom), lineWidth: 1))
        .clipShape(glass)
        .padding(5)
        .tactileWell(palette, radius: 16)
    }

    // MARK: - Urgency + save

    private static let callRed = Color(red: 0.78, green: 0.16, blue: 0.13)

    private var urgencyTray: some View {
        HStack(spacing: 6) {
            ForEach(DiaryFormat.urgencyLevels, id: \.value) { level in
                let chosen = selectedPriority == level.value
                Button {
                    guard !chosen else { return }
                    UISelectionFeedbackGenerator().selectionChanged()
                    selectedPriority = level.value
                } label: {
                    Text(level.label)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.75)
                        .padding(.horizontal, 4)
                }
                // An emergency entry stands out in red once chosen.
                .buttonStyle(BeaconKeyStyle(palette: palette, latched: chosen,
                                            tint: chosen && level.value == "High" ? Self.callRed : nil))
                .frame(height: 42 + (palette.flat ? 0 : BeaconKeyStyle.depth))
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(chosen ? .isSelected : [])
            }
        }
        .beaconTray(palette)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("How urgent?")
    }

    private var saveKey: some View {
        BeaconTrayKey(systemImage: "square.and.pencil", title: String(localized: "Save entry"), palette: palette,
                      height: 46, enabled: hasText && !isSaving) {
            isEditorFocused = false
            let text = newText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else { return }
            newText = ""
            record(text: text, priority: selectedPriority)
        }
        .beaconTray(palette)
    }

    // MARK: - Timeline

    private var timeline: some View {
        let entries = dataStore.newestFirst
        let glass = RoundedRectangle(cornerRadius: 12, style: .continuous)
        return VStack(alignment: .leading, spacing: 0) {
            BeaconScreenHeader(title: String(localized: "Log"), trailing: entries.isEmpty ? nil : String(localized: "Newest first"),
                               lit: !entries.isEmpty, palette: palette)
                .padding(.horizontal, 14)
                .padding(.top, 11)
                .padding(.bottom, 2)
            if entries.isEmpty {
                HStack(alignment: .top, spacing: 10) {
                    Text("No entries yet. Tap a key, or write a note. Each entry keeps the time, your position and battery.")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .beaconInk(palette, dim: true)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    CatMascot(pose: .stoic, height: 84)
                }
                .padding(.horizontal, 14)
                .padding(.top, 8)
                Spacer(minLength: 0)
            } else {
                List {
                    ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                        let previous = index + 1 < entries.count ? entries[index + 1] : nil
                        EntryRow(entry: entry, previous: previous)
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets(top: 8, leading: 14, bottom: 8, trailing: 14))
                            .listRowSeparatorTint(BeaconColors.ink(palette).opacity(0.18))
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
                .clearTextEditorBackground()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(glass.fill(LinearGradient(colors: palette.flat ? [.black, .black]
                                                                   : [Color(white: 0.11), Color(white: 0.03)],
                                              startPoint: .top, endPoint: .bottom)))
        .overlay(glass.strokeBorder(LinearGradient(colors: [Color.black.opacity(0.6), Color.white.opacity(0.18)],
                                                   startPoint: .top, endPoint: .bottom), lineWidth: 1))
        .clipShape(glass)
        .padding(5)
        .tactileWell(palette, radius: 16)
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
            withAnimation { confirmation = String(localized: "Finding your position…") }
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
            showConfirmation(entry.latitude == nil ? String(localized: "Saved, without position") : String(localized: "Saved with your position"))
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
        let palette = TactilePalette.idle(theme)
        HStack(alignment: .top, spacing: 10) {
            Circle()
                .fill(priorityColor(palette))
                .frame(width: 8, height: 8)
                .padding(.top, 5)

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    Text(DiaryFormat.timestamp(entry.date).uppercased())
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .beaconInk(palette, dim: true)
                    Spacer(minLength: 6)
                    Text(DiaryFormat.urgencyLabel(entry.priority).uppercased())
                        .font(.system(size: 10, weight: .heavy, design: .monospaced))
                        .foregroundColor(priorityColor(palette))
                }

                Text(entry.text)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .beaconInk(palette)
                    .fixedSize(horizontal: false, vertical: true)

                if let coordinates = DiaryFormat.coordinates(entry) {
                    detail("location.fill", coordinates + (DiaryFormat.staleNote(entry).map { ", \($0)" } ?? ""), palette)
                }
                if let battery = entry.batteryPercent {
                    detail(batteryIcon(battery), String(localized: "Battery \(battery)%"), palette)
                }
                if let previous, let movement = DiaryFormat.movement(from: previous, to: entry) {
                    detail("point.topleft.down.curvedto.point.bottomright.up", movement, palette)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func detail(_ icon: String, _ text: String, _ palette: TactilePalette) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .bold))
                .frame(width: 14)
            Text(text)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .fixedSize(horizontal: false, vertical: true)
        }
        .beaconInk(palette, dim: true)
    }

    private func priorityColor(_ palette: TactilePalette) -> Color {
        switch entry.priority {
        case "High": return Color(red: 1.0, green: 0.38, blue: 0.32)
        case "Medium": return Color(red: 1.0, green: 0.6, blue: 0.2)
        default: return BeaconColors.ink(palette).opacity(0.55)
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
