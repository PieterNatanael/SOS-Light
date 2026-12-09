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
//  A quick check-in is the same idea for a short stretch: a walk home, a
//  taxi ride, meeting someone new. Pick 15 to 60 minutes, tell someone when
//  you'll message them, and get reminded at that time. It shares the trip
//  plan's store and screens, so only one of the two runs at a time.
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
    /// A quick check-in rather than a full trip plan. Optional so plans
    /// saved by earlier versions still load.
    var quick: Bool?

    var isQuick: Bool { quick == true }

    /// What the screens call it: the user's own words, or a plain name.
    var displayTitle: String {
        let text = destination.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty && isQuick ? "Quick check-in" : text
    }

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

    // Quick check-ins: shorter times throughout.
    static let quickCategoryID = "QUICK_CHECKIN"
    static let safeActionID = "CHECKIN_SAFE"
    static let moreTimeActionID = "CHECKIN_MORE"
    static let quickMinutes = [15, 30, 45, 60]
    static let quickOverdueGrace: TimeInterval = 10 * 60
    static let quickContactAlarmDelay: TimeInterval = 15 * 60
    static let quickExtension: TimeInterval = 15 * 60

    /// How much "extend" adds: an hour for a trip, 15 minutes for a check-in.
    static func extensionTime(for trip: TripPlan) -> TimeInterval {
        trip.isQuick ? quickExtension : 3600
    }

    private static let defaultsKey = "TripPlan.active.v1"
    private static let notificationIDs = ["trip-checkin-1", "trip-checkin-2"]

    @Published private(set) var plan: TripPlan?
    // Set by "I'm back safe" so the sheet can offer to tell the contact.
    @Published var justReturned: TripPlan?
    /// True when the user has turned notifications off: no reminder can
    /// arrive, and the running plan says so.
    @Published private(set) var remindersBlocked = false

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

    /// From the notification's button, where the kind of plan isn't known.
    func extendByDefault() {
        guard let trip = plan else { return }
        extend(by: Self.extensionTime(for: trip))
    }

    func markBack() {
        let wasQuick = plan?.isQuick ?? false
        justReturned = plan
        plan = nil
        save()
        cancelCheckIns()
        // No rating prompt after a check-in: it may have been a frightening
        // walk home, not a day out.
        if !wasQuick { GoodMoments.celebrate() }
    }

    // MARK: Messages

    static func planMessage(_ trip: TripPlan, emergencyNumber: String) -> String {
        if trip.isQuick { return checkInMessage(trip, emergencyNumber: emergencyNumber) }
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

    private static func checkInMessage(_ trip: TripPlan, emergencyNumber: String) -> String {
        var lines = ["CHECK-IN (sent from SOS Light)"]
        if !trip.destination.isEmpty { lines.append("What I'm doing: \(trip.destination)") }
        lines.append("I'll message you by: \(format(trip.returnBy, relative: false))")
        let alarm = format(trip.returnBy.addingTimeInterval(quickContactAlarmDelay), relative: false)
        lines.append("")
        lines.append("If you haven't heard from me by \(alarm), please try to call me. If you can't reach me, call emergency services (\(emergencyNumber)) and tell them what this message says.")
        return lines.joined(separator: "\n")
    }

    static func updateMessage(_ trip: TripPlan) -> String {
        if trip.isQuick {
            return "Check-in update: I need a little longer. I'll message you by \(format(trip.returnBy, relative: false))."
        }
        return "Trip update: I'll be back later than planned, by \(format(trip.returnBy, relative: false)). Same plan otherwise."
    }

    static func backMessage(for trip: TripPlan) -> String {
        trip.isQuick
            ? "I'm safe. No need to worry. Thanks for looking out for me!"
            : "I'm back safe from my trip. No need to worry. Thanks for looking out for me!"
    }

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
        let safe = UNNotificationAction(identifier: safeActionID, title: "I'm Safe", options: [.foreground])
        let moreTime = UNNotificationAction(identifier: moreTimeActionID, title: "15 More Minutes", options: [])
        let quickCategory = UNNotificationCategory(identifier: quickCategoryID, actions: [safe, moreTime], intentIdentifiers: [], options: [])
        center.setNotificationCategories(Set(existing + [category, quickCategory]))
    }

    /// Looks up whether reminders can arrive, for the warning on the
    /// running plan.
    func refreshReminderAccess() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.remindersBlocked = settings.authorizationStatus == .denied
            }
        }
    }

    private func scheduleCheckIns() {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            DispatchQueue.main.async { self.remindersBlocked = !granted }
        }
        cancelCheckIns()
        guard let trip = plan else { return }

        let reminders: [(String, Date, String, String)] = trip.isQuick ? [
            (Self.notificationIDs[0], trip.returnBy,
             "Time to check in",
             "Tap I'm Safe so nobody worries, or add 15 minutes."),
            (Self.notificationIDs[1], trip.returnBy.addingTimeInterval(Self.quickOverdueGrace),
             "You haven't checked in",
             "If you need help, open SOS Light now. If you're fine, tap I'm Safe.")
        ] : [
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
            content.sound = DebugAudio.isMuted ? nil : .default
            content.categoryIdentifier = trip.isQuick ? Self.quickCategoryID : Self.categoryID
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
    /// Open on the quick check-in form (from Safety Tools).
    var startQuick = false
    @ObservedObject private var store = TripPlanStore.shared
    @ObservedObject private var contacts = EmergencyContactsStore.shared
    @StateObject private var presenter = SendLocationPresenter()
    @State private var draft = TripPlan()
    @State private var quickMode = false
    @State private var quickMinutes = 30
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
            .navigationTitle(pageTitle)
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
            store.refreshReminderAccess()
            if startQuick { quickMode = true }
            if draft.contactPhone == nil, let first = contacts.contacts.first {
                draft.contactName = first.name
                draft.contactPhone = first.phone
            }
        }
    }

    private var pageTitle: String {
        if let trip = store.plan ?? store.justReturned {
            return trip.isQuick ? "Check-In" : "Trip Plan"
        }
        return quickMode ? "Quick Check-In" : "Trip Plan"
    }

    // MARK: New plan

    private var form: some View {
        Form {
            Group {
                Section {
                    TactileSegmented(options: [(false, "Trip plan"), (true, "Quick check-in")],
                                     selection: $quickMode, theme: theme)
                        .accessibilityLabel("Kind of plan")
                }
                // The switch brings its own pocket.
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                if quickMode {
                    Section(footer: Text("For a walk home, a taxi ride or meeting someone new. Tell someone when you'll message them. If they hear nothing, they know to call you. SOS Light reminds you at that time.")) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Check in within")
                            TactileSegmented(options: TripPlanStore.quickMinutes.map { ($0, "\($0) min") },
                                             selection: $quickMinutes, theme: theme)
                                .accessibilityLabel("Check in within")
                        }
                        .padding(.vertical, 4)
                        TextField("What and where (optional)", text: $draft.destination)
                            .disableAutocorrection(true)
                    }
                } else {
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
                }
                Section(header: Text("Send to"), footer: Text(contacts.contacts.isEmpty
                                                             ? "Add emergency contacts in Send My Location, or choose someone in Messages."
                                                             : "You'll review the text in Messages before it's sent.")) {
                    if contacts.contacts.isEmpty {
                        Text("Choose in Messages").foregroundColor(theme.textSecondary)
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
                        Label(quickMode ? "Start Check-In & Tell Them" : "Start Trip & Send Plan", systemImage: "paperplane.fill")
                    }
                    .buttonStyle(ThemedPrimaryButtonStyle(theme: theme))
                    // A check-in can start with nothing typed.
                    .disabled(!canStart)
                    .opacity(canStart ? 1 : 0.5)
                }
                // Raised keys sit on the page, not in a row.
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
            }
            .themedRows(theme)
        }
        .themedList(theme)
    }

    private var canStart: Bool {
        quickMode || !draft.destination.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private func startTrip() {
        if quickMode {
            // Only what the check-in form shows goes into the message.
            var checkIn = TripPlan(contactName: draft.contactName, contactPhone: draft.contactPhone)
            checkIn.destination = draft.destination.trimmingCharacters(in: .whitespacesAndNewlines)
            checkIn.returnBy = Date().addingTimeInterval(TimeInterval(quickMinutes * 60))
            checkIn.quick = true
            store.start(checkIn)
        } else {
            store.start(draft)
        }
        if let trip = store.plan {
            send(TripPlanStore.planMessage(trip, emergencyNumber: EmergencyNumbers.primaryNumber), to: trip)
        }
    }

    // MARK: Active plan

    private func activeView(_ trip: TripPlan) -> some View {
        let overdue = now > trip.returnBy
        return Form {
            Group {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(overdue ? "OVERDUE" : (trip.isQuick ? "CHECK-IN RUNNING" : "TRIP IN PROGRESS"))
                            .font(.caption.bold())
                            .foregroundColor(overdue ? .black : .secondary)
                            .padding(.horizontal, overdue ? 8 : 0)
                            .padding(.vertical, overdue ? 3 : 0)
                            .background(overdue ? Color.white : Color.clear)
                            .cornerRadius(4)
                        Text(trip.displayTitle).font(.title3.bold())
                        Text("\(trip.isQuick ? "Check in by" : "Back by") \(TripPlanStore.format(trip.returnBy))")
                            .font(.headline)
                        Text(remainingText(trip.returnBy))
                            .font(.subheadline)
                            .foregroundColor(theme.textSecondary)
                        if let name = trip.contactName {
                            Text(trip.isQuick ? "\(name) is expecting your message" : "Plan for \(name)")
                                .font(.footnote).foregroundColor(theme.textSecondary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section {
                    Button(action: { store.markBack() }) {
                        Label(trip.isQuick ? "I'm Safe" : "I'm Back Safe", systemImage: "checkmark.circle.fill")
                    }
                    .buttonStyle(ThemedPrimaryButtonStyle(theme: theme))
                    Button(action: { extend(trip) }) {
                        Label(trip.isQuick ? "15 More Minutes" : "Extend 1 Hour", systemImage: "clock.arrow.circlepath")
                    }
                    .buttonStyle(ThemedSecondaryButtonStyle(theme: theme))
                    Button(action: {
                        send(TripPlanStore.planMessage(trip, emergencyNumber: EmergencyNumbers.primaryNumber), to: trip)
                    }) {
                        Label(trip.isQuick ? "Send Again" : "Send Plan Again", systemImage: "paperplane")
                    }
                    .buttonStyle(ThemedSecondaryButtonStyle(theme: theme))
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))

                if overdue {
                    Section {
                        Text("Need help? Tap Done, then use START SOS, SEND LOCATION or CALL.")
                            .font(.subheadline.bold())
                    }
                }

                // Without notifications nothing reminds the user, and the
                // screen shouldn't let them think otherwise.
                if store.remindersBlocked {
                    Section {
                        Label("Notifications are off for SOS Light, so it can't remind you. Set your own timer, or allow notifications.", systemImage: "bell.slash.fill")
                            .font(.subheadline)
                        Button("Open Settings") {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        }
                    }
                }

                if let status = presenter.statusMessage {
                    Section { Text(status).font(.footnote.bold()) }
                }
            }
            .themedRows(theme)
        }
        .themedList(theme)
    }

    private func extend(_ trip: TripPlan) {
        store.extend(by: TripPlanStore.extensionTime(for: trip))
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
            Group {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Label(trip.isQuick ? "Glad you're safe" : "Glad you're back safe", systemImage: "checkmark.circle.fill")
                            .font(.title3.bold())
                        Text("Check-in reminders are cancelled.")
                            .foregroundColor(theme.textSecondary)
                    }
                    .padding(.vertical, 4)
                }
                Section {
                    Button(action: { send(TripPlanStore.backMessage(for: trip), to: trip) }) {
                        Label(tellThemTitle(trip), systemImage: "message.fill")
                    }
                    .buttonStyle(ThemedPrimaryButtonStyle(theme: theme))
                    // Not after a check-in: that may have been a frightening
                    // walk home, not a good day out.
                    if !trip.isQuick && GoodMoments.canMentionSupport {
                        Button(action: { showSupport = true }) {
                            Label("SOS Light helped? Leave a tip", systemImage: "heart")
                        }
                        .buttonStyle(ThemedSecondaryButtonStyle(theme: theme))
                    }
                    Button(trip.isQuick ? "Start Another" : "Plan Another Trip") {
                        quickMode = trip.isQuick
                        store.justReturned = nil
                        draft = TripPlan(contactName: draft.contactName, contactPhone: draft.contactPhone)
                    }
                    .buttonStyle(ThemedSecondaryButtonStyle(theme: theme))
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                if let status = presenter.statusMessage {
                    Section { Text(status).font(.footnote.bold()) }
                }
            }
            .themedRows(theme)
        }
        .themedList(theme)
    }

    private func tellThemTitle(_ trip: TripPlan) -> String {
        let what = trip.isQuick ? "I'm Safe" : "I'm Back"
        return trip.contactName.map { "Tell \($0) \(what)" } ?? "Tell Them \(what)"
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
