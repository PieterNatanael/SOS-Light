//
//  EmergencyContactsStore.swift
//  SOS Light
//
//  People to text when the user taps "Send My Location".
//  Stored only on this device (UserDefaults) — never uploaded.
//

import Foundation

struct EmergencyContact: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var phone: String
}

final class EmergencyContactsStore: ObservableObject {
    static let shared = EmergencyContactsStore()

    @Published private(set) var contacts: [EmergencyContact] = []

    private static let defaultsKey = "EmergencyContacts.v1"

    init() {
        load()
    }

    func add(name: String, phone: String) {
        let trimmedPhone = phone.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedPhone.isEmpty else { return }
        // Same number already saved (ignoring spaces, dashes, brackets) — skip.
        let key = Self.normalized(trimmedPhone)
        guard !contacts.contains(where: { Self.normalized($0.phone) == key }) else { return }

        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        contacts.append(EmergencyContact(name: trimmedName.isEmpty ? trimmedPhone : trimmedName, phone: trimmedPhone))
        save()
    }

    func remove(_ contact: EmergencyContact) {
        contacts.removeAll { $0.id == contact.id }
        save()
    }

    var phoneNumbers: [String] {
        contacts.map(\.phone)
    }

    private static func normalized(_ phone: String) -> String {
        phone.filter { $0.isNumber || $0 == "+" }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(contacts) {
            UserDefaults.standard.set(data, forKey: Self.defaultsKey)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: Self.defaultsKey),
              let saved = try? JSONDecoder().decode([EmergencyContact].self, from: data) else { return }
        contacts = saved
    }
}
