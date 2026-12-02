//
//  TripPlanView.swift
//  SOS Light
//
//  Trip plans: before going out, say where you're going and when you'll be
//  back, and text that plan to someone you trust. Search and rescue teams
//  say this is the single most useful thing people can do, because someone
//  knows to raise the alarm and where to send searchers.
//
//  SOS Light has no server, so the app can't alert anyone by itself. The
//  plan works through the person who receives it. The app reminds the user
//  to check in at the return time and makes "I'm back safe" one tap.
//

import SwiftUI
import UserNotifications
import MessageUI

// MARK: - Model & store

struct TripPlan: Codable, Equatable {
    var destination = ""
    var activity = ""
    var people = 1
    var vehicle = ""
    var notes = ""
    var start = Date()
    var returnBy = TripPlan.defaultReturn()
    var contactName: String?
    var contactPhone: String?

    static func defaultReturn() -> Date {
        // Four hours from now, rounded up to the next half hour.
        let base = Date().addingTimeInterval(4 * 3600)
        let minute = Calendar.current.component(.minute, from: base)
        let add = minute == 0 || minute == 30 ? 0 : (minute < 30 ? 30 - minute : 60 - minute)
        let rounded = base.addingTimeInterval(TimeInterval(add * 60))
        // Drop the seconds (date(bySetting:) would jump to the next minute).
        return Calendar.current.dateInterval(of: .minute, for: rounded)?.start ?? rounded
    }
}

final class TripPlanStore: ObservableObject {
    static let shared = TripPlanStore()

    static let categoryID = "TRIP_CHECKIN"
    static let backActionID = "TRIP_BACK"
    static let extendActionID = "TRIP_EXTEND"
    static let overdueGrace: TimeInterval = 30 * 60
    static let contactAlarmDelay: TimeInterval = 60 * 60

    private static let defaultsKey = "TripPlan.active.v1"
    private static let notificationIDs = ["trip-checkin-1", "trip-checkin-2"]

    @Published private(set) var plan: TripPlan?
    // Set by "I'm back safe" so the sheet can offer to tell the contact.
    @Published var justReturned: TripPlan?

    private init() {
        if let data = UserDefaults.standard.data(forKey: Self.defaultsKey),
           let saved = try? JSONDecoder().decode(TripPlan.self, from: data) {
            plan = saved
        }
    }

    var isOverdue: Bool {
        guard let plan else { return false }
        return Date() > plan.returnBy
    }

    func start(_ newPlan: TripPlan) {
        var trip = newPlan
        trip.start = Date()
        plan = trip
        justReturned = nil
        save()
        scheduleCheckIns()
    }

    func extend(by interval: TimeInterval) {
        guard var trip = plan else { return }
        // Extending an overdue trip counts from now, not from the old time.
        trip.returnBy = max(trip.returnBy, Date()).addingTimeInterval(interval)
        plan = trip
        save()
        scheduleCheckIns()
    }

    func markBack() {
        justReturned = plan
        plan = nil
        save()
        cancelCheckIns()
        GoodMoments.celebrate()
    }

    // MARK: Messages

    static func planMessage(_ trip: TripPlan, emergencyNumber: String) -> String {
        var lines = ["TRIP PLAN (sent from SOS Light)"]
        if !trip.destination.isEmpty { lines.append("Going to: \(trip.destination)") }
        if !trip.activity.isEmpty { lines.append("Activity: \(trip.activity)") }
        lines.append("People: \(trip.people)")
        lines.append("Leaving: \(format(trip.start, relative: false))")
        lines.append("Back by: \(format(trip.returnBy, relative: false))")
        if !trip.vehicle.isEmpty { lines.append("Vehicle: \(trip.vehicle)") }
        if !trip.notes.isEmpty { lines.append("Notes: \(trip.notes)") }
        let alarm = format(trip.returnBy.addingTimeInterval(contactAlarmDelay), relative: false)
        lines.append("")
        lines.append("If you haven't heard from me by \(alarm), please try to call me. If you can't reach me, call emergency services (\(emergencyNumber)) and give them this plan.")
        return lines.joined(separator: "\n")
    }

    static func updateMessage(_ trip: TripPlan) -> String {
        "Trip update: I'll be back later than planned, by \(format(trip.returnBy, relative: false)). Same plan otherwise."
    }

    static let backMessage = "I'm back safe from my trip. No need to worry. Thanks for looking out for me!"

    // relative: "today, 7:00 PM" for the app's own screens. Messages use the
    // full date, since the contact may read them the next day.
    static func format(_ date: Date, relative: Bool = true) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        if relative && Calendar.current.isDateInToday(date) {
            formatter.setLocalizedDateFormatFromTemplate("jmm")
            return "today, " + formatter.string(from: date)
        }
        formatter.setLocalizedDateFormatFromTemplate("EEEdMMMjmm")
        return formatter.string(from: date)
    }

    // MARK: Notifications

    static func registerCategory(on center: UNUserNotificationCenter, adding existing: [UNNotificationCategory]) {
        let back = UNNotificationAction(identifier: backActionID, title: "I'm Back Safe", options: [.foreground])
        let extend = UNNotificationAction(identifier: extendActionID, title: "Extend 1 Hour", options: [])
        let category = UNNotificationCategory(identifier: categoryID, actions: [back, extend], intentIdentifiers: [], options: [])
        center.setNotificationCategories(Set(existing + [category]))
    }

    private func scheduleCheckIns() {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
        cancelCheckIns()
        guard let trip = plan else { return }

        let reminders: [(String, Date, String, String)] = [
            (Self.notificationIDs[0], trip.returnBy,
             "Are you back safe?",
             "You planned to be back by now. Tap to check in so nobody worries."),
            (Self.notificationIDs[1], trip.returnBy.addingTimeInterval(Self.overdueGrace),
             "Still out?",
             "If you need help, open SOS Light now. If you're fine, tap I'm Back Safe or extend your trip.")
        ]
        for (id, date, title, body) in reminders where date > Date() {
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            content.sound = .default
            content.categoryIdentifier = Self.categoryID
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: date.timeIntervalSinceNow, repeats: false)
            center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
        }
    }

    private func cancelCheckIns() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: Self.notificationIDs)
        center.removeDeliveredNotifications(withIdentifiers: Self.notificationIDs)
    }

    private func save() {
        if let plan, let data = try? JSONEncoder().encode(plan) {
            UserDefaults.standard.set(data, forKey: Self.defaultsKey)
        } else {
            UserDefaults.standard.removeObject(forKey: Self.defaultsKey)
        }
    }
}

// MARK: - Sheet

struct TripPlanView: View {
    @CurrentTheme private var theme
    @Binding var isPresented: Bool
    @ObservedObject private var store = TripPlanStore.shared
    @ObservedObject private var contacts = EmergencyContactsStore.shared
    @StateObject private var presenter = SendLocationPresenter()
    @State private var draft = TripPlan()
    @State private var now = Date()
    @State private var showSupport = false

    private let clock = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationView {
            Group {
                if let trip = store.plan {
                    activeView(trip)
                } else if let returned = store.justReturned {
                    returnedView(returned)
                } else {
                    form
                }
            }
            .navigationTitle("Trip Plan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { isPresented = false }
                }
            }
        }
        .navigationViewStyle(.stack)
        .preferredColorScheme(.dark)
        .accentColor(theme.isModern ? theme.accent : nil)
        .sheet(isPresented: $showSupport) { SOSRelaxSubscriptionView(isPresented: $showSupport) }
        .onReceive(clock) { now = $0 }
        .onAppear {
            if draft.contactPhone == nil, let first = contacts.contacts.first {
                draft.contactName = first.name
                draft.contactPhone = first.phone
            }
        }
    }

    // MARK: New plan

    private var form: some View {
        Form {
            Section(footer: Text("Before you go out, tell someone where you're going and when you'll be back. If you don't return, they know to raise the alarm and where to send searchers.")) {
                TextField("Where are you going? Route, trail, area", text: $draft.destination)
                    .disableAutocorrection(true) // place names aren't dictionary words
                TextField("Activity (hiking, driving, boating…)", text: $draft.activity)
                Stepper("People in group: \(draft.people)", value: $draft.people, in: 1...50)
                DatePicker("Back by", selection: $draft.returnBy, in: Date()..., displayedComponents: [.date, .hourAndMinute])
            }
            Section(header: Text("Helps searchers")) {
                TextField("Vehicle and where it's parked", text: $draft.vehicle)
                    .disableAutocorrection(true)
                TextField("Notes: clothing colour, gear, medical needs", text: $draft.notes)
            }
            Section(header: Text("Send to"), footer: Text(contacts.contacts.isEmpty
                                                         ? "Add emergency contacts in Send My Location, or choose someone in Messages."
                                                         : "You'll review the text in Messages before it's sent.")) {
                if contacts.contacts.isEmpty {
                    Text("Choose in Messages").foregroundColor(.secondary)
                } else {
                    Picker("Contact", selection: Binding(
                        get: { draft.contactPhone ?? "" },
                        set: { phone in
                            draft.contactPhone = phone.isEmpty ? nil : phone
                            draft.contactName = contacts.contacts.first { $0.phone == phone }?.name
                        })) {
                        ForEach(contacts.contacts) { contact in
                            Text(contact.name).tag(contact.phone)
                        }
                        Text("Choose in Messages").tag("")
                    }
                }
            }
            Section {
                Button(action: startTrip) {
                    Label("Start Trip & Send Plan", systemImage: "paperplane.fill")
                        .font(.headline)
                }
                .disabled(draft.destination.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }

    private func startTrip() {
        store.start(draft)
        if let trip = store.plan {
            send(TripPlanStore.planMessage(trip, emergencyNumber: EmergencyNumbers.primaryNumber), to: trip)
        }
    }

    // MARK: Active plan

    private func activeView(_ trip: TripPlan) -> some View {
        let overdue = now > trip.returnBy
        return Form {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text(overdue ? "OVERDUE" : "TRIP IN PROGRESS")
                        .font(.caption.bold())
                        .foregroundColor(overdue ? .black : .secondary)
                        .padding(.horizontal, overdue ? 8 : 0)
                        .padding(.vertical, overdue ? 3 : 0)
                        .background(overdue ? Color.white : Color.clear)
                        .cornerRadius(4)
                    Text(trip.destination).font(.title3.bold())
                    Text("Back by \(TripPlanStore.format(trip.returnBy))")
                        .font(.headline)
                    Text(remainingText(trip.returnBy))
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    if let name = trip.contactName {
                        Text("Plan for \(name)").font(.footnote).foregroundColor(.secondary)
                    }
                }
                .padding(.vertical, 4)
            }

            Section {
                Button(action: { store.markBack() }) {
                    Label("I'm Back Safe", systemImage: "checkmark.circle.fill").font(.headline)
                }
                Button(action: { extend(trip) }) {
                    Label("Extend 1 Hour", systemImage: "clock.arrow.circlepath")
                }
                Button(action: {
                    send(TripPlanStore.planMessage(trip, emergencyNumber: EmergencyNumbers.primaryNumber), to: trip)
                }) {
                    Label("Send Plan Again", systemImage: "paperplane")
                }
            }

            if overdue {
                Section {
                    Text("Need help? Tap Done, then use START SOS, SEND LOCATION or CALL.")
                        .font(.subheadline.bold())
                }
            }

            if let status = presenter.statusMessage {
                Section { Text(status).font(.footnote.bold()) }
            }
        }
    }

    private func extend(_ trip: TripPlan) {
        store.extend(by: 3600)
        if let updated = store.plan {
            send(TripPlanStore.updateMessage(updated), to: updated)
        }
    }

    private func remainingText(_ returnBy: Date) -> String {
        let minutes = Int(returnBy.timeIntervalSince(now) / 60)
        if minutes < 0 {
            let late = -minutes
            return late < 60 ? "\(late) min late" : "\(late / 60) h \(late % 60) min late"
        }
        return minutes < 60 ? "\(minutes) min left" : "\(minutes / 60) h \(minutes % 60) min left"
    }

    // MARK: Back

    private func returnedView(_ trip: TripPlan) -> some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Glad you're back safe", systemImage: "checkmark.circle.fill")
                        .font(.title3.bold())
                    Text("Check-in reminders are cancelled.")
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 4)
            }
            Section {
                Button(action: { send(TripPlanStore.backMessage, to: trip) }) {
                    Label(trip.contactName.map { "Tell \($0) I'm Back" } ?? "Tell Them I'm Back", systemImage: "message.fill")
                        .font(.headline)
                }
                if GoodMoments.canMentionSupport {
                    Button(action: { showSupport = true }) {
                        Label("SOS Light helped? Leave a tip", systemImage: "heart")
                    }
                }
                Button("Plan Another Trip") {
                    store.justReturned = nil
                    draft = TripPlan(contactName: draft.contactName, contactPhone: draft.contactPhone)
                }
            }
            if let status = presenter.statusMessage {
                Section { Text(status).font(.footnote.bold()) }
            }
        }
    }

    // MARK: Sending

    private func send(_ text: String, to trip: TripPlan) {
        if MFMessageComposeViewController.canSendText() {
            presenter.presentMessageComposer(recipients: trip.contactPhone.map { [$0] } ?? [], body: text)
        } else {
            presenter.presentShareSheet(text: text)
        }
    }
}
