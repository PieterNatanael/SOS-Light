import SwiftUI

struct DiaryView: View {
    @CurrentTheme private var theme
    @ObservedObject var dataStore: DataStore
    @State private var newText: String = ""
    @State private var selectedAngerLevel: String = "Low"
    @FocusState private var isEditorFocused: Bool

    var body: some View {
        ZStack {
            theme.backgroundView

            VStack(spacing: 14) {
                HStack {
                    Text(theme.label("SOS Diary"))
                        .font(theme.titleFont(32))
                        .tracking(theme.titleTracking)
                        .foregroundColor(.white)
                    Spacer()
                    SettingsButton(section: .help)
                }

                ZStack(alignment: .topLeading) {
                    if newText.isEmpty {
                        Text("Write down your SOS Notes here...")
                            .foregroundColor(theme.textSecondary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                    }

                    TextEditor(text: $newText)
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .frame(minHeight: 96, maxHeight: 140)
                        .focused($isEditorFocused)
                        .clearTextEditorBackground()
                }
                .background(theme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(theme.border, lineWidth: 1)
                )
                .cornerRadius(12)

                Picker(selection: $selectedAngerLevel, label: Text("Priority Level")) {
                    Text("Low").tag("Low")
                    Text("Medium").tag("Medium")
                    Text("High").tag("High")
                }
                .pickerStyle(SegmentedPickerStyle())
                .colorScheme(.dark)

                HStack(spacing: 10) {
                    Button(action: {
                        isEditorFocused = false
                        saveEntry()
                        dataStore.saveEntries()
                    }) {
                        Text("New Entry")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(theme.accent)
                            .foregroundColor(theme.onAccent)
                            .cornerRadius(12)
                    }

                    Button(action: {
                        dataStore.exportAllEntries()
                    }) {
                        Text("Export All")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.clear)
                            .foregroundColor(.white)
                            .background(theme.isMidnight ? theme.elevated : Color.clear)
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.isMidnight ? Color.clear : Color.white.opacity(0.8), lineWidth: 1.5))
                            .cornerRadius(12)
                            .cornerRadius(12)
                    }
                }

                List {
                    ForEach(dataStore.entries) { entry in
                        VStack(alignment: .leading) {
                            Text("\(entry.date, formatter: dateFormatter)")
                                .font(.headline)
                                .foregroundColor(.white)
                            Text(entry.text)
                                .font(.body)
                                .foregroundColor(theme.textSecondary)
                            Text("Priority Level: \(entry.angerLevel)")
                                .font(.caption)
                                .foregroundColor(theme.textSecondary)
                        }
                        .listRowBackground(Color.white.opacity(0.06))
                    }
                    .onDelete { indexSet in
                        deleteEntry(at: indexSet)
                        dataStore.saveEntries()
                    }
                }
                .listStyle(.plain)
                .background(Color.clear)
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
            .onDisappear {
                dataStore.saveEntries()
            }
        }
    }

    private func saveEntry() {
        let trimmed = newText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let newEntry = AngerEntry(date: Date(), text: trimmed, angerLevel: selectedAngerLevel)
        dataStore.entries.append(newEntry)
        newText = ""
    }

    private func deleteEntry(at offsets: IndexSet) {
        dataStore.entries.remove(atOffsets: offsets)
    }

    private static let entryDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()

    private var dateFormatter: DateFormatter { Self.entryDateFormatter }
}

struct DiaryView_Previews: PreviewProvider {
    static var previews: some View {
        DiaryView(dataStore: DataStore())
    }
}
