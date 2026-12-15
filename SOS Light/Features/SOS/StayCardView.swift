//
//  StayCardView.swift
//  SOS Light
//
//  "Where I'm Staying": the name and address of the traveller's hotel or
//  host, shown in large type to hand to a taxi driver, shop staff or the
//  police when lost in an unfamiliar city. Filled in once, before going
//  out, ideally written the way locals write it.
//
//  The place's position can be saved too, from GPS while standing there.
//  Point Me Back (StayArrowView.swift) then shows an arrow and the distance
//  to it with no internet.
//
//  Stored only on this iPhone. It leaves the app only when the user taps
//  Directions in Maps, Copy Address or Call.
//

import SwiftUI
import UIKit

// MARK: - Model & store

/// Where the place is, taken from GPS while standing there.
struct StayPin: Codable, Equatable {
    var latitude: Double
    var longitude: Double
    /// How exact GPS was when the spot was saved, in metres.
    var accuracy: Double
    var savedAt: Date
}

struct StayInfo: Codable, Equatable {
    var name = ""
    var address = ""
    var phone = ""
    /// Optional, so details saved before the arrow existed still load.
    var pin: StayPin? = nil

    /// Nothing typed in: there is no card to show anyone.
    var hasNoText: Bool {
        [name, address, phone]
            .allSatisfy { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    var isEmpty: Bool { hasNoText && pin == nil }
}

final class StayInfoStore: ObservableObject {
    static let shared = StayInfoStore()
    private static let defaultsKey = "StayInfo.v1"

    @Published var info: StayInfo {
        didSet { save() }
    }

    private init() {
        if let data = UserDefaults.standard.data(forKey: Self.defaultsKey),
           let saved = try? JSONDecoder().decode(StayInfo.self, from: data) {
            info = saved
        } else {
            info = StayInfo()
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(info) {
            UserDefaults.standard.set(data, forKey: Self.defaultsKey)
        }
    }
}

// MARK: - Card

struct StayCardView: View {
    @Binding var isPresented: Bool
    @ObservedObject private var store = StayInfoStore.shared
    @State private var editing = false
    @State private var savingSpot = false
    @State private var showArrow = false
    @State private var copied = false
    @State private var idleTimerWasDisabled = false

    private var info: StayInfo { store.info }
    private var name: String { info.name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var address: String { info.address.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var phone: String { info.phone.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// What Maps and the clipboard get: the address, or the name if that is
    /// all there is.
    private var destination: String { address.isEmpty ? name : address }
    private var dialable: String { phone.filter { $0.isNumber || $0 == "+" } }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Text("WHERE I'M STAYING")
                            .font(.system(size: 26, weight: .black, design: .rounded))
                            .tracking(1.5)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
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

                    // Nothing typed in yet: adding the name and address
                    // comes first. A spot can still be saved on its own.
                    if info.hasNoText {
                        emptyState
                        editButton
                        actions
                        spot
                    } else {
                        card
                        actions
                        spot
                        editButton
                        tip
                    }
                }
                .padding()
            }
        }
        .sheet(isPresented: $editing) {
            StayInfoEditor(info: store.info, saved: store.info, canClear: !store.info.isEmpty) { updated in
                store.info = updated
            }
        }
        .sheet(isPresented: $savingSpot) { StaySpotSaver() }
        .fullScreenCover(isPresented: $showArrow) {
            if let pin = info.pin {
                StayArrowView(pin: pin, name: name, isPresented: $showArrow)
            }
        }
        // Someone else is reading the screen: don't let it lock meanwhile.
        .onAppear {
            idleTimerWasDisabled = UIApplication.shared.isIdleTimerDisabled
            UIApplication.shared.isIdleTimerDisabled = true
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = idleTimerWasDisabled
        }
    }

    private var editButton: some View {
        Button(action: { editing = true }) {
            Label(info.hasNoText ? String(localized: "Add Where I'm Staying") : String(localized: "Edit"), systemImage: "pencil")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding()
                .background(info.hasNoText ? Color.white : Color.clear)
                .foregroundColor(info.hasNoText ? .black : .white)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.white.opacity(info.hasNoText ? 0 : 0.8), lineWidth: 1.5)
                )
                .cornerRadius(12)
        }
    }

    // Black on white, the easiest to read under street lights or in sun.
    private var card: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: "PLEASE HELP ME GET TO")   // shown to drivers abroad: stays English
                .font(.caption.bold())
                .tracking(1)
                .opacity(0.6)
            if !name.isEmpty {
                Text(name)
                    .font(.system(size: 32, weight: .black, design: .rounded))
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !address.isEmpty {
                Text(address)
                    .font(.system(size: 26, weight: .semibold))
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !phone.isEmpty {
                Label(phone, systemImage: "phone.fill")
                    .font(.title3.bold())
                    .padding(.top, 2)
            }
        }
        .foregroundColor(.black)
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .cornerRadius(14)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var actions: some View {
        // First: the one way back that needs no internet.
        if info.pin != nil {
            outlineButton(String(localized: "Point Me Back"), systemImage: "location.north.fill") { showArrow = true }
        }
        if !destination.isEmpty {
            outlineButton(String(localized: "Directions in Maps"), systemImage: "arrow.triangle.turn.up.right.diamond.fill", action: openDirections)
            outlineButton(copied ? String(localized: "Copied") : String(localized: "Copy Address"), systemImage: copied ? "checkmark" : "doc.on.doc", action: copyAddress)
        }
        if !dialable.isEmpty {
            outlineButton(String(localized: "Call \(phone)"), systemImage: "phone.fill") {
                EmergencyNumbers.call(dialable)
            }
        }
    }

    private func outlineButton(_ title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.headline)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity)
                .padding()
                .foregroundColor(.white)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.8), lineWidth: 1.5))
                .contentShape(Rectangle())
        }
    }

    // The place's position, for the Point Me Back arrow. Saved from GPS, so
    // it can only be done while standing there.
    @ViewBuilder
    private var spot: some View {
        if let pin = info.pin {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text("Point Me Back shows an arrow and the distance, with no internet. Spot saved \(pin.savedText).")
                    .font(.footnote)
                    .foregroundColor(.white.opacity(0.7))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Button("Update") { savingSpot = true }
                    .font(.footnote.bold())
                    .foregroundColor(.white)
                    .accessibilityLabel("Update saved spot")
            }
        } else {
            VStack(alignment: .leading, spacing: 8) {
                outlineButton(String(localized: "Save This Spot"), systemImage: "mappin.and.ellipse") { savingSpot = true }
                Text("At the place now? Save its spot, and Point Me Back can show an arrow and the distance to it later, with no internet.")
                    .font(.footnote)
                    .foregroundColor(.white.opacity(0.7))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var emptyState: some View {
        Text("Save the name and address of your hotel or host before you go out. If you get lost, show this screen to a taxi driver, shop staff or the police. It stays only on this iPhone.")
            .foregroundColor(.white.opacity(0.85))
            .fixedSize(horizontal: false, vertical: true)
    }

    private var tip: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "hand.point.up.left.fill")
                .font(.system(size: 18, weight: .semibold))
                .frame(width: 26)
            Text("Show this screen to a taxi driver, hotel or shop staff, or the police. Directions in Maps needs an internet connection; the card itself works offline.")
                .font(.subheadline)
                .opacity(0.8)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundColor(.white)
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.08))
        .cornerRadius(12)
    }

    // Walking directions in Apple Maps. Maps does the address lookup, so
    // this needs a connection.
    private func openDirections() {
        var components = URLComponents(string: "https://maps.apple.com/")
        components?.queryItems = [
            URLQueryItem(name: "daddr", value: destination.replacingOccurrences(of: "\n", with: ", ")),
            URLQueryItem(name: "dirflg", value: "w")
        ]
        if let url = components?.url {
            UIApplication.shared.open(url)
        }
    }

    // For pasting into a taxi or ride app.
    private func copyAddress() {
        UIPasteboard.general.string = destination
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        copied = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { copied = false }
    }
}

// MARK: - Editor

private struct StayInfoEditor: View {
    @CurrentTheme private var theme
    @State var info: StayInfo
    /// What was saved when the editor opened, to tell if the place changed.
    let saved: StayInfo
    /// Only when a place was already saved; not while typing a new one.
    let canClear: Bool
    let onSave: (StayInfo) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var askAboutSpot = false

    /// A different name or address, with a spot saved for the old one. The
    /// arrow would go on pointing at the old place, so ask before saving.
    private var spotMayBeStale: Bool {
        func tidy(_ text: String) -> String {
            text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        }
        guard saved.pin != nil, !saved.hasNoText else { return false }
        return tidy(info.name) != tidy(saved.name) || tidy(info.address) != tidy(saved.address)
    }

    var body: some View {
        NavigationView {
            Form {
                Group {
                    Section(header: Text("Place")) {
                        TextField("Hotel or host name", text: $info.name)
                            .disableAutocorrection(true)
                    }
                    Section(header: Text("Address"),
                            footer: Text("Write it the way locals write it, in the local language if you can. Copying it from your booking is the easiest way.")) {
                        TextEditor(text: $info.address)
                            .disableAutocorrection(true)
                            .frame(minHeight: 90)
                    }
                    Section(header: Text("Phone (optional)"),
                            footer: Text("Saved only on this iPhone.")) {
                        TextField("Reception or host number", text: $info.phone)
                            .keyboardType(.phonePad)
                            .textContentType(.telephoneNumber)
                    }
                    if canClear {
                        Section {
                            Button("Clear This Place", role: .destructive) {
                                onSave(StayInfo())
                                dismiss()
                            }
                        }
                    }
                }
                .themedRows(theme)
            }
            .themedList(theme)
            .navigationTitle("Where I'm Staying")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if spotMayBeStale {
                            askAboutSpot = true
                        } else {
                            onSave(info)
                            dismiss()
                        }
                    }
                }
            }
            .confirmationDialog("Is this still the same place?", isPresented: $askAboutSpot, titleVisibility: .visible) {
                Button("Same Place, Keep the Spot") {
                    onSave(info)
                    dismiss()
                }
                Button("New Place, Remove the Spot", role: .destructive) {
                    info.pin = nil
                    onSave(info)
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Point Me Back uses a spot you saved earlier. If you have moved, the arrow would point to the old place.")
            }
        }
        .navigationViewStyle(.stack)
    }
}
