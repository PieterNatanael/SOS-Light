//
//  EmergencyCallView.swift
//  SOS Light
//
//  "Call for help": the local emergency number, one tap away. The country
//  comes from the iPhone's region setting and can be changed (travellers).
//  iOS always asks "Call …?" before dialling, so a stray tap can't place a
//  call. The sheet also points to iPhone's own Emergency SOS, which always
//  dials the right local number wherever the phone is.
//

import SwiftUI
import UIKit

// MARK: - Numbers

struct EmergencyService: Hashable {
    let label: String
    let number: String
}

enum EmergencyNumbers {
    private static let regionKey = "EmergencyCall.region"

    // Only numbers we're confident about. Countries not listed fall back to
    // 112 and 911, which most mobile networks route to local services.
    private static let table: [String: [EmergencyService]] = {
        func s(_ label: String, _ number: String) -> EmergencyService { EmergencyService(label: label, number: number) }
        let unified112 = [s("Emergency", "112")]
        var t: [String: [EmergencyService]] = [
            // North America
            "US": [s("Emergency", "911")],
            "CA": [s("Emergency", "911")],
            "MX": [s("Emergency", "911")],
            "PR": [s("Emergency", "911")],
            // Europe
            "GB": [s("Emergency", "999"), s("Also works", "112")],
            "IE": [s("Emergency", "112"), s("Also works", "999")],
            "DE": [s("Ambulance & Fire", "112"), s("Police", "110")],
            "AT": [s("Emergency", "112"), s("Police", "133"), s("Ambulance", "144"), s("Fire", "122")],
            "CH": [s("Emergency", "112"), s("Police", "117"), s("Ambulance", "144"), s("Fire", "118")],
            "FR": [s("Emergency", "112"), s("Ambulance (SAMU)", "15"), s("Police", "17"), s("Fire", "18")],
            "IT": [s("Emergency", "112"), s("Ambulance", "118"), s("Police", "113"), s("Fire", "115")],
            "GR": [s("Emergency", "112"), s("Police", "100"), s("Ambulance", "166"), s("Fire", "199")],
            "PL": [s("Emergency", "112"), s("Police", "997"), s("Ambulance", "999"), s("Fire", "998")],
            "BE": [s("Emergency", "112"), s("Police", "101")],
            "NO": [s("Police", "112"), s("Ambulance", "113"), s("Fire", "110")],
            "UA": [s("Emergency", "112"), s("Police", "102"), s("Ambulance", "103"), s("Fire", "101")],
            // Asia
            "ID": [s("Emergency", "112"), s("Police", "110"), s("Ambulance", "118"), s("Fire", "113")],
            "IN": [s("Emergency", "112"), s("Ambulance", "108"), s("Police", "100"), s("Fire", "101")],
            "SG": [s("Police", "999"), s("Ambulance & Fire", "995")],
            "MY": [s("Emergency", "999"), s("From mobile", "112")],
            "PH": [s("Emergency", "911")],
            "TH": [s("Police", "191"), s("Ambulance", "1669"), s("Fire", "199")],
            "VN": [s("Police", "113"), s("Ambulance", "115"), s("Fire", "114")],
            "JP": [s("Police", "110"), s("Ambulance & Fire", "119")],
            "KR": [s("Ambulance, Fire & Rescue", "119"), s("Police", "112")],
            "CN": [s("Police", "110"), s("Ambulance", "120"), s("Fire", "119")],
            "HK": [s("Emergency", "999")],
            "TW": [s("Police", "110"), s("Ambulance & Fire", "119")],
            "BD": [s("Emergency", "999")],
            "IL": [s("Police", "100"), s("Ambulance", "101"), s("Fire", "102")],
            "AE": [s("Police", "999"), s("Ambulance", "998"), s("Fire", "997")],
            // Oceania
            "AU": [s("Emergency", "000"), s("From mobile", "112")],
            "NZ": [s("Emergency", "111")],
            // Americas
            "BR": [s("Police", "190"), s("Ambulance", "192"), s("Fire", "193")],
            // Africa
            "ZA": [s("From mobile", "112"), s("Police", "10111"), s("Ambulance", "10177")]
        ]
        // Single European emergency number (plus a few neighbours).
        for code in ["NL", "ES", "PT", "SE", "DK", "FI", "IS", "LU", "CZ", "SK", "HU", "SI", "HR",
                     "RO", "BG", "EE", "LV", "LT", "MT", "CY", "LI", "RU", "TR"] {
            t[code] = unified112
        }
        return t
    }()

    static let fallback = [
        EmergencyService(label: "Emergency (most countries)", number: "112"),
        EmergencyService(label: "Emergency (Americas)", number: "911")
    ]

    static var supportedRegions: [String] {
        table.keys.sorted { countryName($0) < countryName($1) }
    }

    static func services(for region: String?) -> [EmergencyService] {
        guard let region, let services = table[region] else { return fallback }
        return services
    }

    static func countryName(_ region: String) -> String {
        Locale.current.localizedString(forRegionCode: region) ?? region
    }

    // The user's choice if they changed it, otherwise the iPhone's region.
    static var currentRegion: String? {
        get {
            if let saved = UserDefaults.standard.string(forKey: regionKey) {
                return saved.isEmpty ? nil : saved
            }
            return Locale.current.regionCode
        }
        set {
            UserDefaults.standard.set(newValue ?? "", forKey: regionKey)
        }
    }

    // Number shown on the SOS screen's Call button.
    static var primaryNumber: String {
        services(for: currentRegion).first?.number ?? "112"
    }

    static func call(_ number: String) {
        guard let url = URL(string: "tel://\(number)") else { return }
        UIApplication.shared.open(url)
    }
}

// MARK: - Sheet

struct EmergencyCallView: View {
    @CurrentTheme private var theme
    @Binding var isPresented: Bool
    @State private var region: String? = EmergencyNumbers.currentRegion
    @State private var showingCountries = false
    @State private var showTellRescuers = false
    @State private var showResponderCard = false

    private var services: [EmergencyService] {
        EmergencyNumbers.services(for: region)
    }

    private var countryLabel: String {
        guard let region else { return "Other country" }
        return EmergencyNumbers.countryName(region)
    }

    private var isKnownCountry: Bool {
        guard let region else { return false }
        return EmergencyNumbers.supportedRegions.contains(region)
    }

    var body: some View {
        ZStack {
            theme.backgroundView

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(theme.label("Call for help"))
                        .font(theme.titleFont(28))
                        .tracking(theme.titleTracking)
                        .foregroundColor(.white)

                    Button(action: { showingCountries = true }) {
                        HStack {
                            Image(systemName: "globe")
                            Text(countryLabel)
                                .font(.subheadline.bold())
                            Spacer()
                            Text("Change")
                                .font(.footnote.bold())
                                .foregroundColor(theme.textSecondary)
                            Image(systemName: "chevron.right")
                                .font(.footnote.bold())
                                .foregroundColor(theme.textSecondary)
                        }
                        .foregroundColor(.white)
                        .padding()
                        .background(theme.surface)
                        .cornerRadius(12)
                    }
                    .accessibilityLabel("Country: \(countryLabel). Change")

                    if !isKnownCountry {
                        Text("We don't have this country's numbers. 112 or 911 reach emergency services on most mobile networks, and iPhone's Emergency SOS (below) always dials the right number.")
                            .font(.footnote)
                            .foregroundColor(theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    ForEach(Array(services.enumerated()), id: \.element) { index, service in
                        callButton(service, primary: index == 0)
                    }

                    tipCard(
                        icon: "iphone.radiowaves.left.and.right",
                        title: "Fastest on any iPhone",
                        text: "Press and hold the side button and either volume button, then drag Emergency SOS. iPhone calls the right local number wherever you are. iPhone 14 and later can also text emergency services by satellite with no signal."
                    )

                    tipCard(
                        icon: "text.bubble",
                        title: "When they answer",
                        text: "Say where you are first, then what happened and how many people need help. Stay on the line and follow their instructions."
                    )

                    Button(action: { showTellRescuers = true }) {
                        Label("Show My Location to Read Out", systemImage: "text.viewfinder")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .foregroundColor(.white)
                            .background(theme.isMidnight ? theme.elevated : Color.clear)
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.isMidnight ? Color.clear : Color.white.opacity(0.8), lineWidth: 1.5))
                            .cornerRadius(12)
                    }

                    Button(action: { showResponderCard = true }) {
                        Label("Show My Medical Info", systemImage: "staroflife")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .foregroundColor(.white)
                            .background(theme.isMidnight ? theme.elevated : Color.clear)
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.isMidnight ? Color.clear : Color.white.opacity(0.8), lineWidth: 1.5))
                            .cornerRadius(12)
                    }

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
        .sheet(isPresented: $showingCountries) {
            CountryPickerView(selection: $region, isPresented: $showingCountries)
        }
        .fullScreenCover(isPresented: $showResponderCard) {
            ResponderCardView(isPresented: $showResponderCard)
        }
        .fullScreenCover(isPresented: $showTellRescuers) {
            TellRescuersView(isPresented: $showTellRescuers)
        }
        .onChange(of: region) { newValue in
            EmergencyNumbers.currentRegion = newValue
        }
    }

    private func callButton(_ service: EmergencyService, primary: Bool) -> some View {
        Button(action: { EmergencyNumbers.call(service.number) }) {
            HStack(spacing: 14) {
                Image(systemName: "phone.fill")
                    .font(.system(size: primary ? 24 : 18, weight: .bold))
                VStack(alignment: .leading, spacing: 2) {
                    Text(service.label.uppercased())
                        .font(.caption.bold())
                        .opacity(0.75)
                    Text("Call \(service.number)")
                        .font(.system(size: primary ? 30 : 20, weight: .black, design: .rounded))
                }
                Spacer()
            }
            .padding(primary ? 20 : 14)
            .frame(maxWidth: .infinity)
            .background(primary ? theme.accent : (theme.isMidnight ? theme.surface : Color.clear))
            .foregroundColor(primary ? theme.onAccent : .white)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Color.white.opacity(primary || theme.isMidnight ? 0 : 0.8), lineWidth: 1.5)
            )
            .cornerRadius(14)
        }
        .accessibilityLabel("Call \(service.label), \(service.number)")
    }

    private func tipCard(icon: String, title: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .frame(width: 26)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(text)
                    .font(.subheadline)
                    .opacity(0.8)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .foregroundColor(.white)
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.surface)
        .cornerRadius(12)
    }
}

struct CountryPickerView: View {
    @Binding var selection: String?
    @Binding var isPresented: Bool
    @State private var search = ""

    private var regions: [String] {
        let all = EmergencyNumbers.supportedRegions
        guard !search.isEmpty else { return all }
        return all.filter { EmergencyNumbers.countryName($0).localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        NavigationView {
            List {
                ForEach(regions, id: \.self) { region in
                    row(title: EmergencyNumbers.countryName(region),
                        detail: EmergencyNumbers.services(for: region).map(\.number).joined(separator: " · "),
                        selected: selection == region) {
                        selection = region
                    }
                }
                row(title: "Other country", detail: "112 · 911", selected: selection == nil || !EmergencyNumbers.supportedRegions.contains(selection ?? "")) {
                    selection = nil
                }
            }
            .searchable(text: $search)
            .navigationTitle("Country")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { isPresented = false }
                }
            }
        }
    }

    private func row(title: String, detail: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: {
            action()
            isPresented = false
        }) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).foregroundColor(.primary)
                    Text(detail).font(.footnote).foregroundColor(.secondary)
                }
                Spacer()
                if selected {
                    Image(systemName: "checkmark").foregroundColor(.accentColor)
                }
            }
        }
    }
}
