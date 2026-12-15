//
//  SafetyToolsView.swift
//  SOS Light
//
//  "Safety Tools": three things for when you feel unsafe but it isn't an
//  emergency yet. A loud alarm, a fake phone call and a quick check-in.
//  Real danger still means the emergency number, so that comes first.
//
//  All three work without internet. None of them contacts anyone by itself:
//  the check-in sends one text when it starts, and the page says so.
//

import SwiftUI

enum SafetyTools {
    static let title = String(localized: "Safety Tools")
    static let icon = "shield.lefthalf.filled"
    static let summary = String(localized: "A loud alarm, a fake phone call and a quick check-in, for when you feel unsafe.")

    /// Search only, as for guide topics. Never shown.
    private static let keywords = [
        "alarm", "siren", "loud", "noise", "scream", "panic", "attack", "attacker",
        "fake call", "fake", "phone call", "ring", "excuse", "pretend",
        "check in", "check-in", "checkin", "timer", "walk home", "walking home",
        "alone", "night", "date", "taxi", "followed", "unsafe", "scared", "afraid",
        "harass", "harassment", "stalker", "personal safety", "safety"
    ]

    /// True if the word appears in the title, the summary or the keywords,
    /// so the Survival Guide's search finds Safety Tools like a topic.
    static func matches(_ word: String) -> Bool {
        ([title, summary] + keywords).contains { $0.localizedCaseInsensitiveContains(word) }
    }
}

/// Pushed inside a NavigationView (the Survival Guide's or Settings').
struct SafetyToolsView: View {
    @CurrentTheme private var theme
    @ObservedObject private var fakeCall = FakeCallStore.shared
    @ObservedObject private var trips = TripPlanStore.shared
    @State private var showCall = false
    @State private var showCheckIn = false

    var body: some View {
        ZStack {
            theme.backgroundView

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("For when something feels wrong but it isn't an emergency yet. All three work without internet.")
                        .font(.subheadline)
                        .foregroundColor(theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    emergency

                    alarmCard

                    fakeCallCard

                    checkInCard
                }
                .padding()
            }
        }
        .navigationTitle(SafetyTools.title)
        .navigationBarTitleDisplayMode(.inline)
        // Presented from out here, not from the buttons, so no text colour
        // set on the page carries into the sheets.
        .background(EmptyView().sheet(isPresented: $showCall) { EmergencyCallView(isPresented: $showCall) })
        .background(EmptyView().sheet(isPresented: $showCheckIn) {
            TripPlanView(isPresented: $showCheckIn, startQuick: true)
        })
    }

    // MARK: Emergency first

    private var emergency: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(theme.textPrimary)
                    .frame(width: 26)
                    .accessibilityHidden(true)
                Text("In danger right now? Call the emergency number. These tools don't call anyone.")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button(action: { showCall = true }) {
                Label("Call for Help", systemImage: "phone.fill")
            }
            .buttonStyle(ThemedSecondaryButtonStyle(theme: theme))
        }
        .themedCard(theme, padding: 14)
    }

    // MARK: Loud alarm

    private var alarmCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            heading(LoudAlarm.icon, LoudAlarm.title)
            paragraph(String(localized: "A siren at full strength, to draw attention and to startle someone who is bothering you. It starts the moment you tap."))
            Button(action: { LoudAlarm.shared.start() }) {
                Label("Sound Alarm", systemImage: "speaker.wave.3.fill")
            }
            .buttonStyle(ThemedPrimaryButtonStyle(theme: theme))
            .accessibilityHint("Starts a loud siren at once")
            note(String(localized: "Sounds in silent mode. Turn the volume up and unplug headphones first. It stops if you lock the phone or leave SOS Light."))
        }
        .themedCard(theme, padding: 14)
    }

    // MARK: Fake call

    private var fakeCallCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            heading(FakeCallStore.icon, FakeCallStore.title)
            paragraph(String(localized: "Your phone rings and shows a caller: a reason to step away, or to look like someone is expecting you."))

            VStack(alignment: .leading, spacing: 6) {
                fieldLabel(String(localized: "Caller name"))
                TextField(FakeCallStore.defaultCaller, text: $fakeCall.callerName)
                    .disableAutocorrection(true)
                    .textInputAutocapitalization(.words)
                    .submitLabel(.done)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .foregroundColor(theme.textPrimary)
                    .tactileWell(.idle(theme), radius: 12)
            }

            VStack(alignment: .leading, spacing: 6) {
                fieldLabel(String(localized: "Rings in"))
                TactileSegmented(options: FakeCallStore.delays.map { ($0, FakeCallStore.delayLabel($0)) },
                                 selection: $fakeCall.delay, theme: theme)
                    .accessibilityLabel("Rings in")
            }

            Button(action: { fakeCall.schedule() }) {
                Label("Start Fake Call", systemImage: "phone.fill")
            }
            .buttonStyle(ThemedPrimaryButtonStyle(theme: theme))
            .accessibilityHint("Your phone rings after the time you chose")

            note(String(localized: "Nobody is really called. With the phone locked it arrives as a notification, so allow notifications when asked; that ring follows your Ring/Silent switch."))
        }
        .themedCard(theme, padding: 14)
    }

    // MARK: Quick check-in

    private var checkInCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            heading("timer", String(localized: "Quick Check-In"))
            paragraph(String(localized: "Walking home, in a taxi, meeting someone new? Text someone that you'll message them within 15 to 60 minutes. SOS Light reminds you when the time is up."))

            if let plan = trips.plan {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: trips.isOverdue ? "exclamationmark.triangle.fill" : "clock")
                        .font(.subheadline.weight(.bold))
                        .accessibilityHidden(true)
                    Text(running(plan))
                        .font(.subheadline.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .foregroundColor(theme.textPrimary)
            }

            Button(action: { showCheckIn = true }) {
                Label(trips.plan == nil ? String(localized: "Start a Check-In") : (trips.plan?.isQuick == true ? String(localized: "Open Check-In") : String(localized: "Open Trip Plan")),
                      systemImage: trips.plan == nil ? "timer" : "arrow.right.circle.fill")
            }
            .buttonStyle(ThemedPrimaryButtonStyle(theme: theme))

            note(String(localized: "SOS Light can't alert anyone by itself. Your text tells them when to expect your message and what to do if it doesn't come."))
        }
        .themedCard(theme, padding: 14)
    }

    private func running(_ plan: TripPlan) -> String {
        let time = TripPlanStore.format(plan.returnBy)
        if plan.isQuick {
            return trips.isOverdue ? String(localized: "Check-in overdue: you said by \(time).") : String(localized: "Check-in running: check in by \(time).")
        }
        return String(localized: "A trip plan is running (back by \(time)). Finish it before starting a check-in.")
    }

    // MARK: Pieces

    private func heading(_ icon: String, _ title: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(theme.accent)
                .frame(width: 26)
                .accessibilityHidden(true)
            Text(title)
                .font(.title3.bold())
                .foregroundColor(theme.textPrimary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private func paragraph(_ text: String) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundColor(theme.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundColor(theme.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func fieldLabel(_ text: String) -> some View {
        Text(theme.label(text))
            .font(.caption.bold())
            .tracking(theme.isModern ? 0 : 1)
            .foregroundColor(theme.textSecondary)
    }
}
