import CoreLocation
import Foundation

/// One diary entry. The diary began as an "anger diary", so entries are still
/// stored under the "angerEntries" key and the priority under "angerLevel".
/// Keeping those names means entries from older versions load unchanged;
/// the newer fields are optional and simply missing on old entries.
struct DiaryEntry: Identifiable, Codable {
    var id: UUID
    let date: Date
    var text: String
    var priority: String // "Low", "Medium" or "High"
    var latitude: Double?
    var longitude: Double?
    var accuracy: Double?
    var locationDate: Date?
    var batteryPercent: Int?

    enum CodingKeys: String, CodingKey {
        case id, date, text
        case priority = "angerLevel"
        case latitude, longitude, accuracy, locationDate, batteryPercent
    }

    init(id: UUID = UUID(), date: Date = Date(), text: String, priority: String,
         location: CLLocation? = nil, batteryPercent: Int? = nil) {
        self.id = id
        self.date = date
        self.text = text
        self.priority = priority
        if let location {
            latitude = location.coordinate.latitude
            longitude = location.coordinate.longitude
            accuracy = location.horizontalAccuracy >= 0 ? location.horizontalAccuracy : nil
            locationDate = location.timestamp
        }
        self.batteryPercent = batteryPercent
    }

    var location: CLLocation? {
        guard let latitude, let longitude else { return nil }
        return CLLocation(
            coordinate: CLLocationCoordinate2D(latitude: latitude, longitude: longitude),
            altitude: 0,
            horizontalAccuracy: accuracy ?? -1,
            verticalAccuracy: -1,
            timestamp: locationDate ?? date
        )
    }
}

/// Text for showing and sharing diary entries.
enum DiaryFormat {
    static func coordinates(_ entry: DiaryEntry) -> String? {
        guard let lat = entry.latitude, let lon = entry.longitude else { return nil }
        var text = String(format: "%.6f, %.6f", lat, lon)
        if let accuracy = entry.accuracy {
            text += " (±\(Int(accuracy.rounded())) m)"
        }
        return text
    }

    static func mapLink(_ entry: DiaryEntry) -> String? {
        guard let lat = entry.latitude, let lon = entry.longitude else { return nil }
        return String(format: "https://maps.google.com/?q=%.6f,%.6f", lat, lon)
    }

    /// "Position from 12 min earlier" when the fix is older than the entry.
    static func staleNote(_ entry: DiaryEntry) -> String? {
        guard let fixDate = entry.locationDate else { return nil }
        let minutes = Int(entry.date.timeIntervalSince(fixDate) / 60)
        guard minutes >= 2 else { return nil }
        if minutes < 60 { return String(localized: "position from \(minutes) min earlier") }
        let hours = minutes / 60
        return hours == 1
            ? String(localized: "position from 1 hour earlier")
            : String(localized: "position from \(hours) hours earlier")
    }

    /// How far and which way the person moved since the previous entry,
    /// e.g. "Moved 1.2 km NE in 40 min". Nil if either has no position.
    static func movement(from previous: DiaryEntry, to entry: DiaryEntry) -> String? {
        guard let a = previous.location, let b = entry.location else { return nil }
        let meters = b.distance(from: a)
        let seconds = entry.date.timeIntervalSince(previous.date)
        // Within GPS error: treat as not having moved.
        let noise = max(30, (previous.accuracy ?? 0) + (entry.accuracy ?? 0))
        if meters < noise {
            return seconds < 60
                ? String(localized: "Same place as the entry before")
                : String(localized: "Same place as the entry before, \(duration(seconds)) later")
        }
        let when = seconds < 60 ? String(localized: "in under a minute") : String(localized: "in \(duration(seconds))")
        return String(localized: "Moved \(distance(meters)) \(direction(from: a.coordinate, to: b.coordinate)) \(when)")
    }

    /// What each stored priority is called on screen. The stored values stay
    /// "Low", "Medium" and "High" so older entries keep working.
    static let urgencyLevels: [(value: String, label: String)] = [
        ("Low", String(localized: "Just a note")),
        ("Medium", String(localized: "Need help soon")),
        ("High", String(localized: "Emergency"))
    ]

    static func urgencyLabel(_ priority: String) -> String {
        urgencyLevels.first { $0.value == priority }?.label ?? priority
    }

    static func shareText(_ entry: DiaryEntry) -> String {
        var lines = ["\(timestamp(entry.date)) · \(urgencyLabel(entry.priority))", entry.text]
        if let coordinates = coordinates(entry) {
            var line = String(localized: "Position: \(coordinates)")
            if let note = staleNote(entry) { line += ", \(note)" }
            lines.append(line)
        }
        if let link = mapLink(entry) { lines.append(String(localized: "Map: \(link)")) }
        if let battery = entry.batteryPercent { lines.append(String(localized: "Battery: \(battery)%")) }
        return lines.joined(separator: "\n")
    }

    static func exportText(_ entries: [DiaryEntry]) -> String {
        let oldestFirst = entries.sorted { $0.date < $1.date }
        let blocks = oldestFirst.map(shareText)
        return ([String(localized: "SOS Light log (oldest first)")] + blocks + [String(localized: "Sent from SOS Light")])
            .joined(separator: "\n\n")
    }

    static func timestamp(_ date: Date) -> String {
        timestampFormatter.string(from: date)
    }

    private static let timestampFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()

    private static func distance(_ meters: CLLocationDistance) -> String {
        if meters >= 1000 { return String(format: "%.1f km", meters / 1000) }
        return "\(Int((meters / 10).rounded()) * 10) m"
    }

    private static func duration(_ seconds: TimeInterval) -> String {
        let minutes = max(0, Int((seconds / 60).rounded()))
        if minutes < 60 { return String(localized: "\(minutes) min") }
        let hours = minutes / 60, rest = minutes % 60
        return rest == 0 ? String(localized: "\(hours) h") : String(localized: "\(hours) h \(rest) min")
    }

    private static func direction(from a: CLLocationCoordinate2D, to b: CLLocationCoordinate2D) -> String {
        let lat1 = a.latitude * .pi / 180, lat2 = b.latitude * .pi / 180
        let dLon = (b.longitude - a.longitude) * .pi / 180
        let y = sin(dLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
        return HeadingMath.cardinal(atan2(y, x) * 180 / .pi)
    }
}
