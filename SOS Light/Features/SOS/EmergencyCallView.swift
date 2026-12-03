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
    //
    // The countries added in December 2026 (everything below "Added 2026-12")
    // come from the UK government's foreign travel advice ("Emergency services
    // in …" on gov.uk), cross-checked against a second source. Where the two
    // disagreed about a service, that line was left out (Sri Lanka's fire
    // number, for example) or the whole country was (Senegal, Zambia, Samoa
    // and others). First entry = the number on the SOS screen's Call button.
    private static let table: [String: [EmergencyService]] = {
        func s(_ label: String, _ number: String) -> EmergencyService { EmergencyService(label: label, number: number) }
        let unified112 = [s("Emergency", "112")]
        let unified911 = [s("Emergency", "911")]
        let unified999 = [s("Emergency", "999")]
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
            "ZA": [s("From mobile", "112"), s("Police", "10111"), s("Ambulance", "10177")],

            // MARK: Added 2026-12
            // Africa
            "EG": [s("Police", "122"), s("Ambulance", "123"), s("Fire", "180"), s("Tourist police", "126")],
            "MA": [s("Police", "190"), s("Ambulance & Fire", "150"), s("Gendarmerie, outside cities", "177")],
            "TN": [s("Police", "197"), s("Ambulance", "190"), s("Fire", "198")],
            "KE": [s("Emergency", "999"), s("Also works", "112")],
            "UG": [s("Emergency", "999"), s("Also works", "112")],
            "MU": [s("Police", "999"), s("Ambulance", "114"), s("Fire", "115")],
            "ET": [s("Emergency", "911"), s("Ambulance, Addis Ababa", "907")],
            "RW": [s("Police", "112")],
            "NA": [s("Police", "10111"), s("From mobile", "112")],
            "BW": [s("Police", "999"), s("Ambulance", "997"), s("Fire", "998")],
            "CV": [s("Police", "132"), s("Ambulance", "130"), s("Fire", "131")],
            // Americas
            "AR": [s("Police", "911"), s("Ambulance", "107"), s("Fire", "100")],
            "CL": [s("Police", "133"), s("Ambulance", "131"), s("Fire", "132")],
            "CO": [s("Emergency", "123"), s("Fire", "119")],
            "PE": [s("Police", "105"), s("Ambulance", "106"), s("Fire", "116")],
            "CU": [s("Police", "106"), s("Ambulance", "104"), s("Fire", "105")],
            "JM": [s("Police", "119"), s("Ambulance & Fire", "110")],
            "BO": [s("Police", "110"), s("Ambulance", "118"), s("Fire", "119")],
            "PA": [s("Emergency", "911"), s("Police", "104"), s("Ambulance & Fire", "103")],
            "GT": [s("Police", "110"), s("Ambulance & Fire", "122")],
            "BS": [s("Emergency", "911"), s("Also works", "919")],
            "PY": [s("Police", "911"), s("Ambulance", "141"), s("Fire", "132")],
            "BB": [s("Police", "211"), s("Ambulance", "511"), s("Fire", "311")],
            "TT": [s("Police", "999"), s("Ambulance", "811"), s("Fire", "990")],
            "AG": [s("Emergency", "911"), s("Also works", "999")],
            "AW": [s("Ambulance & Fire", "911"), s("Police", "100")],
            // Asia and the Middle East
            "LK": [s("Police", "119"), s("Ambulance", "1990")],
            "NP": [s("Police", "100"), s("Ambulance", "102"), s("Fire", "101"), s("Tourist police", "1144")],
            "KH": [s("Police", "117"), s("Ambulance", "119"), s("Fire", "118")],
            "LA": [s("Police", "1191"), s("Ambulance", "1195"), s("Fire", "1190")],
            "MM": [s("Police", "199"), s("Ambulance", "192"), s("Fire", "191")],
            "MV": [s("Police", "119"), s("Ambulance", "102"), s("Fire", "118")],
            "PK": [s("Police", "15"), s("Ambulance", "1122")],
            "SA": [s("Emergency", "911"), s("Without a local SIM", "112")],
            "OM": [s("Emergency", "9999")],
            "LB": [s("Police", "112"), s("Ambulance", "140"), s("Fire", "175")],
            "MN": [s("Police", "102"), s("Ambulance", "103"), s("Fire", "101")],
            "KZ": [s("Emergency", "112"), s("Police", "102"), s("Ambulance", "103"), s("Fire", "101")],
            "UZ": [s("Police", "102"), s("Ambulance", "103"), s("Fire", "101"), s("Also works", "112")],
            "KG": [s("Police", "102"), s("Ambulance", "103"), s("Fire", "101"), s("Also works", "112")],
            "TJ": [s("Police", "102"), s("Ambulance", "103"), s("Fire", "101")],
            "AZ": [s("Police", "102"), s("Ambulance", "103"), s("Fire", "101")],
            "AM": [s("Emergency", "911"), s("Also works", "112")],
            "BN": [s("Police", "993"), s("Ambulance", "991"), s("Fire", "995")],
            "BT": [s("Police", "113"), s("Ambulance", "112"), s("Fire", "110")],
            // Europe
            "AL": [s("Emergency", "112"), s("Ambulance", "127"), s("Fire", "128")],
            "RS": [s("Emergency", "112"), s("Police", "192"), s("Ambulance", "194"), s("Fire", "193")],
            "XK": [s("Emergency", "112"), s("Police", "192"), s("Ambulance", "194"), s("Fire", "193")],
            "MK": [s("Police", "192"), s("Ambulance", "194"), s("Fire", "193")],
            "BA": [s("Police", "122"), s("Ambulance", "124"), s("Fire", "123")],
            "BY": [s("Police", "102"), s("Ambulance", "103"), s("Fire", "101")],
            "AD": [s("Police", "110"), s("Ambulance", "116"), s("Fire", "118"), s("Mountain rescue", "112")],
            "SM": [s("Police", "112"), s("Ambulance", "118"), s("Fire", "115")],
            "GI": [s("Emergency", "999"), s("Also works", "112")],
            // Oceania
            "FJ": [s("Emergency", "911"), s("Fire", "910")],
            "PF": [s("Police", "17"), s("Ambulance", "15"), s("Fire", "18")],
            "NC": [s("Police", "17"), s("Ambulance", "15"), s("Fire", "18")],
            "PG": [s("Police", "112"), s("Ambulance", "111"), s("Fire", "110")]
        ]
        // Single European emergency number (plus a few neighbours).
        for code in ["NL", "ES", "PT", "SE", "DK", "FI", "IS", "LU", "CZ", "SK", "HU", "SI", "HR",
                     "RO", "BG", "EE", "LV", "LT", "MT", "CY", "LI", "RU", "TR",
                     // Added 2026-12: one number for everything.
                     "GE", "MD", "ME", "MC", "KW", "TZ", "NG", "GH"] {
            t[code] = unified112
        }
        for code in ["CR", "DO", "EC", "UY", "VE", "SV", "HN", "BZ", "LC", "KY", "BM", "JO"] {
            t[code] = unified911
        }
        for code in ["SC", "QA", "BH", "MO"] {
            t[code] = unified999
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

    /// Only a country the user picked themselves; nil while the app is still
    /// following the iPhone's region, or after choosing "Other country".
    static var chosenRegion: String? {
        guard let saved = UserDefaults.standard.string(forKey: regionKey), !saved.isEmpty else { return nil }
        return saved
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
                            .background(theme.isModern ? theme.elevated : Color.clear)
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.isModern ? Color.clear : Color.white.opacity(0.8), lineWidth: 1.5))
                            .cornerRadius(12)
                    }

                    Button(action: { showResponderCard = true }) {
                        Label("Show My Medical Info", systemImage: "staroflife")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .foregroundColor(.white)
                            .background(theme.isModern ? theme.elevated : Color.clear)
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.isModern ? Color.clear : Color.white.opacity(0.8), lineWidth: 1.5))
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
            .background(primary ? theme.accent : (theme.isModern ? theme.surface : Color.clear))
            .foregroundColor(primary ? theme.onAccent : .white)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Color.white.opacity(primary || theme.isModern ? 0 : 0.8), lineWidth: 1.5)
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
                Section(footer: Text("Numbers can change. If one doesn't connect, try 112 or 911, or use iPhone's Emergency SOS, which always calls the right local number.")) {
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
