//
//  LocationMessageService.swift
//  SOS Light
//
//  Gets a quick location fix and builds the "I need help" text message.
//

import CoreLocation
import UIKit

// One-shot location for the Send My Location sheet. Uses the most recent
// fix the system already has (instant), then asks for a fresh one.
final class OneShotLocationProvider: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var location: CLLocation?
    @Published private(set) var authorizationStatus: CLAuthorizationStatus
    @Published private(set) var isLocating = false

    private let manager = CLLocationManager()

    override init() {
        authorizationStatus = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }

    var isDenied: Bool {
        authorizationStatus == .denied || authorizationStatus == .restricted
    }

    func refresh() {
        switch authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            if location == nil, let cached = manager.location {
                location = cached
            }
            isLocating = true
            manager.requestLocation()
        default:
            break
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        if authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways {
            refresh()
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        isLocating = false
        guard let newest = locations.last else { return }
        // Keep the better reading if the fresh one is much less accurate.
        if let current = location,
           newest.horizontalAccuracy > current.horizontalAccuracy * 2,
           newest.timestamp.timeIntervalSince(current.timestamp) < 60 {
            return
        }
        location = newest
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        isLocating = false
    }
}

enum LocationMessageBuilder {
    static func message(location: CLLocation?, now: Date = Date(), batteryLevel: Float) -> String {
        var lines = [String(localized: "SOS - I need help.")]

        if let location {
            let lat = String(format: "%.6f", location.coordinate.latitude)
            let lon = String(format: "%.6f", location.coordinate.longitude)
            lines.append(String(localized: "My location: \(lat), \(lon)"))
            if location.horizontalAccuracy >= 0 {
                lines.append(String(localized: "Accuracy: about \(Int(location.horizontalAccuracy.rounded())) m"))
            }
            // Google Maps links open on both iPhone and Android, in the app or a browser.
            let mapURL = "https://maps.google.com/?q=\(lat),\(lon)"
            lines.append(String(localized: "Map: \(mapURL)"))

            let age = now.timeIntervalSince(location.timestamp)
            if age > 120 {
                lines.append(String(localized: "(Location is from \(relativeAge(age)) ago)"))
            }
        } else {
            lines.append(String(localized: "My location is not available right now."))
        }

        lines.append(String(localized: "Time: \(timestamp(now))"))
        if batteryLevel >= 0 {
            lines.append(String(localized: "Battery: \(Int((batteryLevel * 100).rounded()))%"))
        }
        lines.append(String(localized: "Sent from SOS Light"))
        return lines.joined(separator: "\n")
    }

    static func currentBatteryLevel() -> Float {
        let device = UIDevice.current
        device.isBatteryMonitoringEnabled = true
        return device.batteryLevel // -1 when unknown (e.g. Simulator)
    }

    private static func timestamp(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    private static func relativeAge(_ seconds: TimeInterval) -> String {
        let minutes = Int(seconds / 60)
        if minutes < 60 { return String(localized: "\(minutes) min") }
        let hours = minutes / 60
        return hours == 1 ? String(localized: "1 hour") : String(localized: "\(hours) hours")
    }
}
