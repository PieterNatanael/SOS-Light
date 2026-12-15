//
//  ResponderCardView.swift
//  SOS Light
//
//  "For Responders": the things a paramedic or rescuer needs to know in the
//  first minute — name, age, blood type, allergies, medicines, conditions,
//  who to contact, languages. Shown in large type to hand the phone over.
//
//  Stored only on this iPhone and never sent anywhere. Because this card
//  is inside the app, it can't be read while the phone is locked, so the
//  screen also explains how to set up iPhone's own Medical ID, which can.
//

import SwiftUI
import UIKit

// MARK: - Model & store

struct ResponderInfo: Codable, Equatable {
    var name = ""
    var birthYear = ""
    var bloodType = ""
    var allergies = ""
    var medications = ""
    var conditions = ""
    var languages = ""
    var notes = ""

    var isEmpty: Bool {
        [name, birthYear, bloodType, allergies, medications, conditions, languages, notes]
            .allSatisfy { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    var ageText: String? {
        guard let year = Int(birthYear.trimmingCharacters(in: .whitespaces)),
              let current = Calendar.current.dateComponents([.year], from: Date()).year,
              year > 1900, year <= current else { return nil }
        return String(localized: "Born \(year) (about \(current - year))")
    }
}

final class ResponderInfoStore: ObservableObject {
    static let shared = ResponderInfoStore()
    private static let defaultsKey = "ResponderInfo.v1"

    @Published var info: ResponderInfo {
        didSet { save() }
    }

    private init() {
        if let data = UserDefaults.standard.data(forKey: Self.defaultsKey),
           let saved = try? JSONDecoder().decode(ResponderInfo.self, from: data) {
            info = saved
        } else {
            info = ResponderInfo()
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(info) {
            UserDefaults.standard.set(data, forKey: Self.defaultsKey)
        }
    }
}

// MARK: - Card

struct ResponderCardView: View {
    @Binding var isPresented: Bool
    @ObservedObject private var store = ResponderInfoStore.shared
    @ObservedObject private var contacts = EmergencyContactsStore.shared
    @State private var editing = false
    @State private var idleTimerWasDisabled = false

    private var info: ResponderInfo { store.info }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Text("FOR RESPONDERS")
                            .font(.system(size: 26, weight: .black, design: .rounded))
                            .tracking(1.5)
                        Spacer()
                        Button(action: { isPresented = false }) {
                            Image(systemName: "xmark")
                                .font(.system(size: 18, weight: .bold))
                                .padding(10)
                                .overlay(Circle().stroke(Color.white.opacity(0.5), lineWidth: 1))
                        }
                        .accessibilityLabel("Close")
                    }
                    .foregroundColor(.white)

                    if info.isEmpty {
                        emptyState
                    } else {
                        card
                    }

                    Button(action: { editing = true }) {
                        Label(info.isEmpty ? String(localized: "Add My Info") : String(localized: "Edit"), systemImage: "pencil")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(info.isEmpty ? Color.white : Color.clear)
                            .foregroundColor(info.isEmpty ? .black : .white)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.white.opacity(info.isEmpty ? 0 : 0.8), lineWidth: 1.5)
                            )
                            .cornerRadius(12)
                    }

                    medicalIDTip
                }
                .padding()
            }
        }
        .sheet(isPresented: $editing) {
            ResponderInfoEditor(info: store.info) { updated in
                store.info = updated
            }
        }
        .onAppear {
            idleTimerWasDisabled = UIApplication.shared.isIdleTimerDisabled
            UIApplication.shared.isIdleTimerDisabled = true
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = idleTimerWasDisabled
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 14) {
            if !info.name.isEmpty {
                Text(info.name)
                    .font(.system(size: 32, weight: .black, design: .rounded))
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let age = info.ageText {
                Text(age).font(.title3.bold()).opacity(0.85)
            }
            field(String(localized: "BLOOD TYPE"), info.bloodType, large: true)
            field(String(localized: "ALLERGIES"), info.allergies, large: true)
            field(String(localized: "MEDICATIONS"), info.medications)
            field(String(localized: "MEDICAL CONDITIONS"), info.conditions)
            field(String(localized: "LANGUAGES"), info.languages)
            field(String(localized: "NOTES"), info.notes)

            if !contacts.contacts.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("EMERGENCY CONTACTS")
                        .font(.caption.bold()).tracking(1).opacity(0.6)
                    ForEach(contacts.contacts) { contact in
                        Button(action: { EmergencyNumbers.call(contact.phone.filter { $0.isNumber || $0 == "+" }) }) {
                            HStack {
                                Text(contact.name).font(.headline)
                                Spacer()
                                Label(contact.phone, systemImage: "phone.fill")
                                    .font(.subheadline.bold())
                            }
                            .foregroundColor(.white)
                        }
                        .accessibilityLabel("Call \(contact.name), \(contact.phone)")
                    }
                }
            }
        }
        .foregroundColor(.white)
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.35), lineWidth: 1))
    }

    @ViewBuilder
    private func field(_ title: String, _ value: String, large: Bool = false) -> some View {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.caption.bold()).tracking(1).opacity(0.6)
                Text(trimmed)
                    .font(large ? .title2.bold() : .title3.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
        }
    }

    private var emptyState: some View {
        Text("Add what a paramedic or rescuer should know if you can't tell them yourself: blood type, allergies, medicines, conditions and languages. It stays only on this iPhone.")
            .foregroundColor(.white.opacity(0.85))
            .fixedSize(horizontal: false, vertical: true)
    }

    private var medicalIDTip: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "staroflife.fill")
                .font(.system(size: 18, weight: .semibold))
                .frame(width: 26)
            VStack(alignment: .leading, spacing: 4) {
                Text("Also set up Medical ID").font(.headline)
                Text("Responders can read iPhone's Medical ID from the Lock Screen without your passcode, even if you're unconscious. Open the Health app, tap your picture, then Medical ID, and turn on Show When Locked.")
                    .font(.subheadline)
                    .opacity(0.8)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .foregroundColor(.white)
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.08))
        .cornerRadius(12)
    }
}

// MARK: - Editor

private struct ResponderInfoEditor: View {
    @CurrentTheme private var theme
    @State var info: ResponderInfo
    let onSave: (ResponderInfo) -> Void
    @Environment(\.dismiss) private var dismiss

    private static let bloodTypes = ["", "A+", "A−", "B+", "B−", "AB+", "AB−", "O+", "O−"]

    var body: some View {
        NavigationView {
            Form {
                Group {
                    Section {
                        TextField("Full name", text: $info.name)
                            .textContentType(.name)
                        TextField("Year of birth", text: $info.birthYear)
                            .keyboardType(.numberPad)
                        Picker("Blood type", selection: $info.bloodType) {
                            ForEach(Self.bloodTypes, id: \.self) { type in
                                Text(type.isEmpty ? String(localized: "Don't know") : type).tag(type)
                            }
                        }
                    }

                    Section(header: Text("Allergies")) {
                        TextEditor(text: $info.allergies).frame(minHeight: 60)
                    }
                    Section(header: Text("Medications")) {
                        TextEditor(text: $info.medications).frame(minHeight: 60)
                    }
                    Section(header: Text("Medical conditions")) {
                        TextEditor(text: $info.conditions).frame(minHeight: 60)
                    }
                    Section(header: Text("Languages I speak")) {
                        TextField("e.g. English, Bahasa Indonesia", text: $info.languages)
                    }
                    Section(header: Text("Other notes"),
                            footer: Text("Saved only on this iPhone. Emergency contacts come from Send My Location.")) {
                        TextEditor(text: $info.notes).frame(minHeight: 60)
                    }
                }
                .themedRows(theme)
            }
            .themedList(theme)
            .navigationTitle("My Info")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(info)
                        dismiss()
                    }
                }
            }
        }
    }
}
