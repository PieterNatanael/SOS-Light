//
//  SendLocationView.swift
//  SOS Light
//
//  "Send My Location": one tap opens a text to the user's emergency contacts
//  with coordinates, a map link, the time and battery level. Plain SMS can
//  get through on a weak signal without mobile data. iOS never lets apps
//  send texts silently — the user always taps Send in the Messages sheet.
//

import SwiftUI
import MessageUI
import ContactsUI

struct SendLocationView: View {
    @CurrentTheme private var theme
    @Binding var isPresented: Bool

    @StateObject private var locationProvider = OneShotLocationProvider()
    @ObservedObject private var contactsStore = EmergencyContactsStore.shared
    @StateObject private var presenter = SendLocationPresenter()
    @State private var showTellRescuers = false

    private var messageText: String {
        LocationMessageBuilder.message(
            location: locationProvider.location,
            batteryLevel: LocationMessageBuilder.currentBatteryLevel()
        )
    }

    var body: some View {
        ZStack {
            theme.backgroundView

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(theme.label("Send my location"))
                        .font(theme.titleFont(28))
                        .tracking(theme.titleTracking)
                        .foregroundColor(.white)

                    locationCard

                    VStack(spacing: 10) {
                        Button(action: sendText) {
                            Label(
                                contactsStore.contacts.isEmpty ? "Send Text Message" : "Text My Emergency Contacts",
                                systemImage: "message.fill"
                            )
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(theme.accent)
                            .foregroundColor(theme.onAccent)
                            .cornerRadius(12)
                        }

                        Button(action: { presenter.presentShareSheet(text: messageText) }) {
                            Label("Share Another Way", systemImage: "square.and.arrow.up")
                                .font(.subheadline.bold())
                                .frame(maxWidth: .infinity)
                                .padding()
                                .foregroundColor(.white)
                                .background(theme.isMidnight ? theme.elevated : Color.clear)
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.isMidnight ? Color.clear : Color.white.opacity(0.8), lineWidth: 1.5))
                            .cornerRadius(12)
                        }

                        if let status = presenter.statusMessage {
                            Text(status)
                                .font(.footnote.bold())
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                        }
                    }

                    Button(action: { showTellRescuers = true }) {
                        Label("Read Out to Rescuers", systemImage: "text.viewfinder")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .foregroundColor(.white)
                            .background(theme.isMidnight ? theme.elevated : Color.clear)
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.isMidnight ? Color.clear : Color.white.opacity(0.8), lineWidth: 1.5))
                            .cornerRadius(12)
                    }

                    messagePreview

                    contactsSection

                    Text("Text messages can get through on a weak signal, even without mobile data. If you are in immediate danger, call your local emergency number. iPhone 14 and later can also text emergency services by satellite when there is no signal at all.")
                        .font(.footnote)
                        .foregroundColor(theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    Button("Close") {
                        isPresented = false
                    }
                    .font(.headline.bold())
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.white.opacity(0.12))
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
                .padding()
            }
        }
        .fullScreenCover(isPresented: $showTellRescuers) {
            TellRescuersView(isPresented: $showTellRescuers)
        }
        .onAppear {
            locationProvider.refresh()
            EmergencyContext.markSOSUsed()
        }
    }

    // MARK: Sections

    private var locationCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            if locationProvider.isDenied {
                Text("Location access is off, so your coordinates can't be included. You can still send the message.")
                    .font(.subheadline)
                    .foregroundColor(.white)
                Button("Turn On in Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                .font(.subheadline.bold())
                .foregroundColor(.white)
            } else if let location = locationProvider.location {
                HStack {
                    Image(systemName: "location.fill")
                    Text(String(format: "%.6f, %.6f", location.coordinate.latitude, location.coordinate.longitude))
                        .font(.system(.title3, design: .monospaced).bold())
                }
                .foregroundColor(.white)
                Text(location.horizontalAccuracy >= 0
                     ? "Accuracy: about \(Int(location.horizontalAccuracy.rounded())) m"
                     : "Accuracy unknown")
                    .font(.footnote)
                    .foregroundColor(theme.textSecondary)
            } else {
                HStack(spacing: 10) {
                    ProgressView().tint(.white)
                    Text("Finding your location…")
                        .foregroundColor(.white)
                }
            }

            if !locationProvider.isDenied {
                Button(action: { locationProvider.refresh() }) {
                    Label(locationProvider.isLocating ? "Updating…" : "Update Location", systemImage: "arrow.clockwise")
                        .font(.footnote.bold())
                        .foregroundColor(theme.textSecondary)
                }
                .disabled(locationProvider.isLocating)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(theme.border, lineWidth: 1)
        )
        .cornerRadius(12)
    }

    private var messagePreview: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(theme.label("Message preview"))
                .font(.caption.bold())
                .tracking(1)
                .foregroundColor(theme.textSecondary)
            Text(messageText)
                .font(.system(.footnote, design: .monospaced))
                .foregroundColor(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.surface)
        .cornerRadius(12)
    }

    private var contactsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(theme.label("Emergency contacts"))
                .font(.caption.bold())
                .tracking(1)
                .foregroundColor(theme.textSecondary)

            if contactsStore.contacts.isEmpty {
                Text("Add the people you'd want to reach in an emergency. They're saved only on this iPhone.")
                    .font(.footnote)
                    .foregroundColor(theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            ForEach(contactsStore.contacts) { contact in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(contact.name)
                            .font(.subheadline.bold())
                        Text(contact.phone)
                            .font(.footnote)
                            .foregroundColor(theme.textSecondary)
                    }
                    Spacer()
                    Button(action: { contactsStore.remove(contact) }) {
                        Image(systemName: "minus.circle.fill")
                            .font(.title3)
                            .foregroundColor(theme.textSecondary)
                    }
                    .accessibilityLabel("Remove \(contact.name)")
                }
                .foregroundColor(.white)
                .padding(.vertical, 4)
            }

            Button(action: { presenter.presentContactPicker() }) {
                Label("Add From Contacts", systemImage: "person.crop.circle.badge.plus")
                    .font(.subheadline.bold())
                    .foregroundColor(.white)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(theme.border, lineWidth: 1)
        )
        .cornerRadius(12)
    }

    private func sendText() {
        if MFMessageComposeViewController.canSendText() {
            presenter.presentMessageComposer(recipients: contactsStore.phoneNumbers, body: messageText)
        } else {
            // No SMS on this device (iPad without cellular, Simulator):
            // fall back to the share sheet so the message can still go out.
            presenter.presentShareSheet(text: messageText)
        }
    }
}

// MARK: - UIKit presenter
// Message composer, contact picker and share sheet are presented from the
// top-most UIKit view controller; wrapping them as SwiftUI sheets is
// unreliable (the contact picker in particular dismisses itself).

final class SendLocationPresenter: NSObject, ObservableObject, MFMessageComposeViewControllerDelegate, CNContactPickerDelegate {
    @Published var statusMessage: String?

    func presentMessageComposer(recipients: [String], body: String) {
        let composer = MFMessageComposeViewController()
        composer.messageComposeDelegate = self
        composer.recipients = recipients
        composer.body = body
        present(composer)
    }

    func presentShareSheet(text: String) {
        let activity = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        if let popover = activity.popoverPresentationController, let top = Self.topViewController() {
            popover.sourceView = top.view
            popover.sourceRect = CGRect(x: top.view.bounds.midX, y: top.view.bounds.midY, width: 0, height: 0)
            popover.permittedArrowDirections = []
        }
        present(activity)
    }

    func presentContactPicker() {
        let picker = CNContactPickerViewController()
        picker.delegate = self
        // Only phone numbers; picking a number returns that single property.
        // The picker runs out of process, so no Contacts permission is needed.
        picker.displayedPropertyKeys = [CNContactPhoneNumbersKey]
        picker.predicateForEnablingContact = NSPredicate(format: "phoneNumbers.@count > 0")
        picker.predicateForSelectionOfContact = NSPredicate(format: "phoneNumbers.@count == 1")
        present(picker)
    }

    // MARK: MFMessageComposeViewControllerDelegate

    func messageComposeViewController(_ controller: MFMessageComposeViewController, didFinishWith result: MessageComposeResult) {
        controller.dismiss(animated: true)
        switch result {
        case .sent:
            statusMessage = "Message sent."
        case .failed:
            statusMessage = "Message failed to send. Try again, or move to get a better signal."
        default:
            statusMessage = nil
        }
    }

    // MARK: CNContactPickerDelegate

    // Contact with exactly one number selected directly.
    func contactPicker(_ picker: CNContactPickerViewController, didSelect contact: CNContact) {
        guard let number = contact.phoneNumbers.first?.value.stringValue else { return }
        EmergencyContactsStore.shared.add(name: Self.displayName(contact), phone: number)
    }

    // A specific number chosen from a contact with several.
    func contactPicker(_ picker: CNContactPickerViewController, didSelect contactProperty: CNContactProperty) {
        guard let number = (contactProperty.value as? CNPhoneNumber)?.stringValue else { return }
        EmergencyContactsStore.shared.add(name: Self.displayName(contactProperty.contact), phone: number)
    }

    private static func displayName(_ contact: CNContact) -> String {
        CNContactFormatter.string(from: contact, style: .fullName) ?? ""
    }

    // MARK: Presentation helpers

    private func present(_ viewController: UIViewController) {
        Self.topViewController()?.present(viewController, animated: true)
    }

    private static func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let window = scenes.flatMap(\.windows).first { $0.isKeyWindow } ?? scenes.first?.windows.first
        var top = window?.rootViewController
        while let presented = top?.presentedViewController {
            top = presented
        }
        return top
    }
}
