//
//  TellRescuersView.swift
//  SOS Light
//
//  "Tell Rescuers": your position in huge, high-contrast type, to read out
//  to an emergency operator or hold up to a rescuer. GPS works with no
//  mobile signal or data, so this works fully offline.
//
//  Shown three ways, because operators ask in different ways:
//  decimal degrees (what most systems take), degrees-minutes-seconds
//  (aviation, maritime, many mountain rescue teams) and a Plus Code
//  (short, easy to read aloud, works in Google Maps).
//

import SwiftUI
import CoreLocation
import UIKit

// MARK: - Coordinate formats

enum CoordinateFormatter {
    static func decimal(_ value: CLLocationDegrees) -> String {
        String(format: "%.5f", value)
    }

    // 6° 10′ 30.4″ S
    static func dms(_ value: CLLocationDegrees, isLatitude: Bool) -> String {
        let hemisphere = isLatitude ? (value >= 0 ? "N" : "S") : (value >= 0 ? "E" : "W")
        var totalSeconds = (abs(value) * 3600 * 10).rounded() / 10
        let degrees = Int(totalSeconds / 3600)
        totalSeconds -= Double(degrees) * 3600
        let minutes = Int(totalSeconds / 60)
        let seconds = totalSeconds - Double(minutes) * 60
        return String(format: "%d° %02d′ %04.1f″ %@", degrees, minutes, seconds, hemisphere)
    }

    // Open Location Code ("Plus Code"), standard 10-digit precision
    // (about 14 × 14 m). Spec: github.com/google/open-location-code
    static func plusCode(latitude: CLLocationDegrees, longitude: CLLocationDegrees) -> String {
        let alphabet = Array("23456789CFGHJMPQRVWX")
        let precision = 8000.0 // 1 / 0.000125°, the 5th pair's resolution
        let lat = min(max(latitude, -90), 90)
        var lng = longitude.truncatingRemainder(dividingBy: 360)
        if lng >= 180 { lng -= 360 }
        if lng < -180 { lng += 360 }

        var latInt = Int(((lat + 90) * precision).rounded(.down))
        var lngInt = Int(((lng + 180) * precision).rounded(.down))
        latInt = min(latInt, Int(180 * precision) - 1) // the North Pole sits in the last cell
        lngInt = min(max(lngInt, 0), Int(360 * precision) - 1)

        var code = ""
        for _ in 0..<5 {
            code = String(alphabet[latInt % 20]) + String(alphabet[lngInt % 20]) + code
            latInt /= 20
            lngInt /= 20
        }
        let split = code.index(code.startIndex, offsetBy: 8)
        return code[..<split] + "+" + code[split...]
    }
}

// MARK: - Screen

struct TellRescuersView: View {
    @Binding var isPresented: Bool
    @StateObject private var locationProvider = OneShotLocationProvider()
    @State private var now = Date()
    @State private var copied = false
    @State private var idleTimerWasDisabled = false
    @State private var showResponderCard = false

    private let clock = Timer.publish(every: 5, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        Text("TELL RESCUERS")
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

                    if locationProvider.isDenied {
                        deniedCard
                    } else if let location = locationProvider.location {
                        locationDetails(location)
                    } else {
                        HStack(spacing: 12) {
                            ProgressView().tint(.white)
                            Text("Finding your location… This works without mobile signal, but can take a minute. Go somewhere with open sky if you can.")
                                .foregroundColor(.white)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding()
                    }

                    howToSay

                    Button(action: { showResponderCard = true }) {
                        Label("Show My Medical Info", systemImage: "staroflife")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .foregroundColor(.white)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.white.opacity(0.8), lineWidth: 1.5)
                            )
                    }
                }
                .padding()
            }
        }
        .onAppear {
            locationProvider.refresh()
            EmergencyContext.markSOSUsed()
            // Keep the screen on while someone reads it out.
            idleTimerWasDisabled = UIApplication.shared.isIdleTimerDisabled
            UIApplication.shared.isIdleTimerDisabled = true
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = idleTimerWasDisabled
        }
        .fullScreenCover(isPresented: $showResponderCard) {
            ResponderCardView(isPresented: $showResponderCard)
        }
        .onReceive(clock) { now = $0 }
    }

    // MARK: Sections

    @ViewBuilder
    private func locationDetails(_ location: CLLocation) -> some View {
        let lat = location.coordinate.latitude
        let lng = location.coordinate.longitude

        VStack(alignment: .leading, spacing: 14) {
            coordinateBlock(title: String(localized: "LATITUDE"), decimal: CoordinateFormatter.decimal(lat),
                            dms: CoordinateFormatter.dms(lat, isLatitude: true))
            coordinateBlock(title: String(localized: "LONGITUDE"), decimal: CoordinateFormatter.decimal(lng),
                            dms: CoordinateFormatter.dms(lng, isLatitude: false))

            VStack(alignment: .leading, spacing: 4) {
                Text("PLUS CODE")
                    .font(.caption.bold())
                    .tracking(1)
                    .opacity(0.6)
                Text(CoordinateFormatter.plusCode(latitude: lat, longitude: lng))
                    .font(.system(size: 30, weight: .black, design: .monospaced))
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                    .textSelection(.enabled)
            }
        }
        .foregroundColor(.white)
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.35), lineWidth: 1))

        VStack(alignment: .leading, spacing: 6) {
            if location.horizontalAccuracy >= 0 {
                infoRow("scope", String(localized: "Accurate to about \(Int(location.horizontalAccuracy.rounded())) m"))
            }
            if location.verticalAccuracy > 0 {
                infoRow("mountain.2", String(localized: "Altitude about \(Int(location.altitude.rounded())) m"))
            }
            infoRow("clock", ageText(location.timestamp))
        }

        HStack(spacing: 10) {
            pillButton(locationProvider.isLocating ? String(localized: "Updating…") : String(localized: "Update"), icon: "arrow.clockwise") {
                locationProvider.refresh()
            }
            .disabled(locationProvider.isLocating)

            pillButton(copied ? String(localized: "Copied") : String(localized: "Copy"), icon: copied ? "checkmark" : "doc.on.doc") {
                copy(location)
            }
        }
    }

    private func pillButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color.white)
                .foregroundColor(.black)
                .cornerRadius(12)
        }
    }

    private func coordinateBlock(title: String, decimal: String, dms: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption.bold())
                .tracking(1)
                .opacity(0.6)
            Text(decimal)
                .font(.system(size: 40, weight: .black, design: .monospaced))
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .textSelection(.enabled)
            Text(dms)
                .font(.system(.title3, design: .monospaced).bold())
                .opacity(0.8)
        }
        .accessibilityElement(children: .combine)
    }

    private var deniedCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Location access is off, so SOS Light can't show where you are.")
                .foregroundColor(.white)
                .fixedSize(horizontal: false, vertical: true)
            Button("Turn On in Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .font(.headline)
            .foregroundColor(.black)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color.white)
            .clipShape(Capsule())
            Text("Describe where you are instead: the trail or road, the last place you passed, and anything you can see (rivers, peaks, buildings, signs).")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.8))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding()
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.35), lineWidth: 1))
    }

    private var howToSay: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("HOW TO READ IT OUT")
                .font(.caption.bold())
                .tracking(1)
                .opacity(0.6)
            Text("1. Say \"My GPS coordinates are…\"\n2. Latitude first, then longitude. Say each digit slowly, and say \"minus\" if there is a minus sign.\n3. Ask them to read it back to you.\n4. Then say what happened, how many people, and any injuries.")
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundColor(.white)
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.08))
        .cornerRadius(14)
    }

    private func infoRow(_ icon: String, _ text: String) -> some View {
        Label(text, systemImage: icon)
            .font(.subheadline.bold())
            .foregroundColor(.white.opacity(0.85))
    }

    // MARK: Helpers

    private func ageText(_ timestamp: Date) -> String {
        let seconds = max(0, Int(now.timeIntervalSince(timestamp)))
        if seconds < 60 { return String(localized: "Updated just now") }
        let minutes = seconds / 60
        if minutes < 60 { return String(localized: "Updated \(minutes) min ago — tap Update") }
        return String(localized: "Updated over an hour ago — tap Update")
    }

    private func copy(_ location: CLLocation) {
        let lat = location.coordinate.latitude
        let lng = location.coordinate.longitude
        UIPasteboard.general.string = "\(CoordinateFormatter.decimal(lat)), \(CoordinateFormatter.decimal(lng)) (\(CoordinateFormatter.plusCode(latitude: lat, longitude: lng)))"
        copied = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { copied = false }
    }
}
