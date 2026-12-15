//
//  FindNearbyView.swift
//  SOS Light
//
//  "Find Nearby": one tap to search a maps app for the nearest hospital,
//  pharmacy, police station or embassy. SOS Light has no place data of its
//  own, so the search runs in Apple Maps or Google Maps.
//
//  The link carries the phone's position when SOS Light has one. Without
//  it, Apple Maps searches wherever its map was last showing, which can be
//  another city (seen in testing: London results for a phone in Paris).
//  Nothing else is sent: the word searched for and, at most, the position.
//

import CoreLocation
import SwiftUI
import UIKit

// MARK: - Places

enum NearbyPlace: String, CaseIterable, Identifiable {
    case hospital, pharmacy, police, embassy

    var id: String { rawValue }

    var title: String {
        switch self {
        case .hospital: return String(localized: "Hospital")
        case .pharmacy: return String(localized: "Pharmacy")
        case .police: return String(localized: "Police station")
        case .embassy: return String(localized: "Embassy or consulate")
        }
    }

    var icon: String {
        switch self {
        case .hospital: return "cross.fill"
        case .pharmacy: return "pills.fill"
        case .police: return "shield.fill"
        case .embassy: return "building.columns.fill"
        }
    }

    var hint: String {
        switch self {
        case .hospital: return String(localized: "When you can get there yourself. In an emergency, call first.")
        case .pharmacy: return String(localized: "Medicines and basic supplies.")
        case .police: return String(localized: "To report a theft or a lost passport and get a written report.")
        case .embassy: return String(localized: "Look for your own country's in the results.")
        }
    }

    /// What is typed into the maps app's search for you.
    var query: String {
        switch self {
        case .hospital: return "hospital"
        case .pharmacy: return "pharmacy"
        case .police: return "police station"
        case .embassy: return "embassy"
        }
    }
}

// MARK: - Maps apps

enum MapsApp: String, CaseIterable, Identifiable {
    case apple, google

    var id: String { rawValue }

    var name: String {
        switch self {
        case .apple: return "Apple Maps"
        case .google: return "Google Maps"
        }
    }

    /// A search link, centred on `coordinate` when there is one. The Google
    /// link opens the Google Maps app when it is installed and the website
    /// in Safari when it isn't.
    func searchURL(for query: String, near coordinate: CLLocationCoordinate2D?) -> URL? {
        // About 10 m: plenty for "search around here".
        let position = coordinate.map { String(format: "%.4f,%.4f", $0.latitude, $0.longitude) }
        switch self {
        case .apple:
            var components = URLComponents(string: "https://maps.apple.com/")
            var items = [URLQueryItem(name: "q", value: query)]
            if let position {
                items.append(URLQueryItem(name: "sll", value: position))
            }
            components?.queryItems = items
            return components?.url
        case .google:
            if let position,
               let words = query.addingPercentEncoding(withAllowedCharacters: .alphanumerics) {
                // The form Google Maps itself uses for a search at a place.
                return URL(string: "https://www.google.com/maps/search/\(words)/@\(position),14z")
            }
            var components = URLComponents(string: "https://www.google.com/maps/search/")
            components?.queryItems = [
                URLQueryItem(name: "api", value: "1"),
                URLQueryItem(name: "query", value: query)
            ]
            return components?.url
        }
    }
}

enum FindNearby {
    static let title = String(localized: "Find Nearby")
    static let icon = "mappin.circle.fill"
    static let storageKey = "FindNearby.mapsApp"
    static let summary = String(localized: "Search your maps app for the nearest hospital, pharmacy, police station or embassy.")

    /// Search only, as for guide topics. Never shown.
    private static let keywords = [
        "hospital", "clinic", "doctor", "emergency room", "pharmacy", "chemist",
        "drugstore", "medicine", "police", "station", "embassy", "consulate",
        "nearby", "nearest", "closest", "near me", "map", "maps", "find", "where",
        "directions", "stolen", "passport"
    ]

    /// True if the word appears in the title, the places or the keywords, so
    /// the Survival Guide's search finds Find Nearby like a topic.
    static func matches(_ word: String) -> Bool {
        ([title] + keywords + NearbyPlace.allCases.map(\.title))
            .contains { $0.localizedCaseInsensitiveContains(word) }
    }

    /// The maps app chosen on the page; Apple Maps until one is picked.
    static func app(stored: String) -> MapsApp {
        MapsApp(rawValue: stored) ?? .apple
    }

    /// A fix older than this may be from before a bus or train ride, so it
    /// is left out rather than sending the search to the wrong area.
    static let freshness: TimeInterval = 15 * 60

    static func open(_ place: NearbyPlace, in app: MapsApp, near location: CLLocation?) {
        var coordinate: CLLocationCoordinate2D?
        if let location, location.horizontalAccuracy >= 0,
           Date().timeIntervalSince(location.timestamp) < freshness {
            coordinate = location.coordinate
        }
        guard let url = app.searchURL(for: place.query, near: coordinate) else { return }
        UIApplication.shared.open(url)
    }
}

// MARK: - Page

/// Pushed inside a NavigationView (the Survival Guide's or Settings').
struct FindNearbyView: View {
    @CurrentTheme private var theme
    @AppStorage(FindNearby.storageKey) private var storedApp = MapsApp.apple.rawValue
    // The same quick fix Send My Location uses. It asks for location access
    // the first time; the page works without it.
    @StateObject private var locator = OneShotLocationProvider()
    @State private var showCall = false

    private var app: MapsApp { FindNearby.app(stored: storedApp) }

    var body: some View {
        ZStack {
            theme.backgroundView

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Text("Opens your maps app and searches around where you are. The results come from the maps app, not from SOS Light.")
                        .font(.subheadline)
                        .foregroundColor(theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    emergency

                    places

                    mapsChoice

                    tips
                }
                .padding()
            }
        }
        .navigationTitle(FindNearby.title)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { locator.refresh() }
        // Presented from out here, not from the button, so no text colour
        // set on the page carries into the sheet.
        .background(EmptyView().sheet(isPresented: $showCall) { EmergencyCallView(isPresented: $showCall) })
    }

    // MARK: Emergency first

    // Searching a map is for when there is time. Anyone who opens this page
    // in a real emergency is sent to the phone first.
    private var emergency: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(theme.textPrimary)
                    .frame(width: 26)
                    .accessibilityHidden(true)
                Text("Someone badly hurt or in danger? Call the emergency number before you look for a place.")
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

    // MARK: Places

    private var places: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(theme.label(String(localized: "Find the nearest")))
                .font(theme.isModern ? .title3.bold() : .caption.bold())
                .tracking(theme.isModern ? 0 : 1)
                .foregroundColor(theme.isModern ? theme.textPrimary : theme.textSecondary)

            VStack(spacing: 0) {
                ForEach(Array(NearbyPlace.allCases.enumerated()), id: \.element) { index, place in
                    if index > 0 {
                        Rectangle()
                            .fill(theme.isModern ? theme.elevated : Color.white.opacity(0.12))
                            .frame(height: 1)
                            .padding(.leading, 52)
                    }
                    Button(action: { FindNearby.open(place, in: app, near: locator.location) }) {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: place.icon)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(theme.accent)
                                .frame(width: 26)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(place.title)
                                    .font(.headline)
                                    .foregroundColor(theme.textPrimary)
                                Text(place.hint)
                                    .font(.subheadline)
                                    .foregroundColor(theme.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .multilineTextAlignment(.leading)
                            Spacer(minLength: 8)
                            // An arrow out of the app, not a chevron: this
                            // leaves SOS Light.
                            Image(systemName: "arrow.up.right")
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(theme.textSecondary)
                                .padding(.top, 3)
                        }
                        .padding(14)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Find the nearest \(place.title.lowercased()) in \(app.name)")
                    .accessibilityHint(place.hint)
                }
            }
            .tactileWell(.idle(theme), radius: theme.cardRadius)
        }
    }

    // MARK: Maps app

    private var mapsChoice: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(theme.label(String(localized: "Search in")))
                .font(theme.isModern ? .title3.bold() : .caption.bold())
                .tracking(theme.isModern ? 0 : 1)
                .foregroundColor(theme.isModern ? theme.textPrimary : theme.textSecondary)

            TactileSegmented(options: MapsApp.allCases.map { ($0.rawValue, $0.name) },
                             selection: $storedApp, theme: theme)
                .accessibilityLabel("Search in")

            Text("Pick the one that works best where you are. Without the Google Maps app, that search opens in Safari.")
                .font(.footnote)
                .foregroundColor(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Tips

    private var tips: some View {
        VStack(alignment: .leading, spacing: 12) {
            tip("wifi", String(localized: "Needs internet, unless you downloaded a map of the area in that maps app before you lost signal."))
            tip("location.fill", String(localized: "SOS Light passes your position to the maps app so it searches the right area. With Location off for SOS Light, the maps app may search wherever its map was last showing: check the results are near you."))
            tip("clock", String(localized: "Call ahead if you can. Opening hours vary, and not every hospital has an emergency room."))
        }
        .themedCard(theme, padding: 14)
    }

    private func tip(_ icon: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(theme.textSecondary)
                .frame(width: 26)
                .accessibilityHidden(true)
            Text(text)
                .font(.subheadline)
                .foregroundColor(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
