import CoreLocation

// Shared heading helpers used by the compass, direction arrow and map arrow.
enum HeadingMath {
    // True north when iOS can provide it (needs a location fix); otherwise
    // magnetic. trueHeading is -1 when invalid, which would skew any arrow.
    static func bestHeading(_ heading: CLHeading) -> Double {
        heading.trueHeading >= 0 ? heading.trueHeading : heading.magneticHeading
    }

    // Returns a new rotation that reaches `target` (mod 360) from `current`
    // via the shortest turn, so animations never spin the long way around
    // when crossing 0°/360°.
    static func continuousRotation(from current: Double, to target: Double) -> Double {
        var delta = (target - current).truncatingRemainder(dividingBy: 360)
        if delta > 180 { delta -= 360 }
        if delta < -180 { delta += 360 }
        return current + delta
    }

    /// Eight-point compass name, e.g. 247° → "SW".
    static func cardinal(_ degrees: Double) -> String {
        let names = [String(localized: "N", comment: "Compass direction abbreviation"), String(localized: "NE", comment: "Compass direction abbreviation"), String(localized: "E", comment: "Compass direction abbreviation"), String(localized: "SE", comment: "Compass direction abbreviation"), String(localized: "S", comment: "Compass direction abbreviation"), String(localized: "SW", comment: "Compass direction abbreviation"), String(localized: "W", comment: "Compass direction abbreviation"), String(localized: "NW", comment: "Compass direction abbreviation")]
        return names[Int((normalized(degrees) + 22.5) / 45) % 8]
    }

    /// Spoken form for VoiceOver, e.g. "south-west".
    static func cardinalWords(_ degrees: Double) -> String {
        let names = [String(localized: "north", comment: "Compass direction, spoken by VoiceOver"), String(localized: "north-east", comment: "Compass direction, spoken by VoiceOver"), String(localized: "east", comment: "Compass direction, spoken by VoiceOver"), String(localized: "south-east", comment: "Compass direction, spoken by VoiceOver"), String(localized: "south", comment: "Compass direction, spoken by VoiceOver"), String(localized: "south-west", comment: "Compass direction, spoken by VoiceOver"), String(localized: "west", comment: "Compass direction, spoken by VoiceOver"), String(localized: "north-west", comment: "Compass direction, spoken by VoiceOver")]
        return names[Int((normalized(degrees) + 22.5) / 45) % 8]
    }

    /// Signed turn from `heading` to `target`, in -180...180.
    /// Positive means turn right (clockwise).
    static func turn(from heading: Double, to target: Double) -> Double {
        var delta = normalized(target - heading)
        if delta > 180 { delta -= 360 }
        return delta
    }

    /// Compass direction of the straight line from one coordinate to
    /// another, in degrees (-180...180; 0 is north, 90 east).
    static func bearing(from: CLLocationCoordinate2D, to: CLLocationCoordinate2D) -> Double {
        let fromLat = from.latitude * .pi / 180
        let toLat = to.latitude * .pi / 180
        let dLon = (to.longitude - from.longitude) * .pi / 180
        let y = sin(dLon) * cos(toLat)
        let x = cos(fromLat) * sin(toLat) - sin(fromLat) * cos(toLat) * cos(dLon)
        return atan2(y, x) * 180 / .pi
    }

    // Normalizes any angle into 0..<360 for display.
    static func normalized(_ degrees: Double) -> Double {
        let value = degrees.truncatingRemainder(dividingBy: 360)
        return value < 0 ? value + 360 : value
    }
}

final class CompassLocationManager: NSObject, ObservableObject {
    private let locationManager = CLLocationManager()
    private let geocoder = CLGeocoder()

    // 0..<360, for the text label.
    @Published var heading: Double = 0
    // Unwrapped (may exceed 360 or go negative) so the dial animates smoothly.
    @Published var dialRotation: Double = 0
    @Published var altitude: Double = 0
    @Published var verticalAccuracy: CLLocationAccuracy = -1
    @Published var accuracy: CLLocationAccuracy = 0
    @Published var coordinates: CLLocationCoordinate2D?

    /// False on devices without a magnetometer (and in the Simulator).
    @Published var hasHeading = CLLocationManager.headingAvailable()
    /// Degrees of possible error in the heading; negative means invalid.
    @Published var headingAccuracy: Double = -1
    /// True north needs a location fix; until then the heading is magnetic.
    @Published var isTrueNorth = false
    /// The place name lookup failed (usually no internet) and none is known.
    @Published var placeNameNeedsInternet = false

    /// The heading is missing or may be off by more than 20°, usually
    /// because of nearby metal, magnets or an uncalibrated compass.
    var isHeadingUnreliable: Bool {
        hasHeading && (headingAccuracy < 0 || headingAccuracy > 20)
    }

    @Published var placeName: String = String(localized: "Unknown Location")
    @Published var country: String = ""
    @Published var administrativeArea: String = ""
    @Published var subAdministrativeArea: String = ""
    @Published var locality: String = ""
    @Published var subLocality: String = ""
    @Published var thoroughfare: String = ""

    // Apple rate-limits reverse geocoding; firing it on every GPS tick made
    // requests fail and the place name flicker back to "Unknown Location".
    private var lastGeocodedLocation: CLLocation?
    private var lastGeocodeDate: Date?
    private let geocodeMinDistance: CLLocationDistance = 100
    private let geocodeMinInterval: TimeInterval = 60

    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.headingFilter = 1
    }

    // Started/stopped with the Compass tab's visibility so GPS and the
    // magnetometer don't keep running after the user leaves the tab.
    func start() {
        #if DEBUG
        // For screenshots in the Simulator, which has no compass:
        // launch with -FakeHeading 200 (and optionally -FakeHeadingAccuracy 40).
        if UserDefaults.standard.object(forKey: "FakeHeading") != nil {
            let value = UserDefaults.standard.double(forKey: "FakeHeading")
            hasHeading = true
            heading = value
            dialRotation = -value
            headingAccuracy = UserDefaults.standard.object(forKey: "FakeHeadingAccuracy") != nil
                ? UserDefaults.standard.double(forKey: "FakeHeadingAccuracy") : 5
            isTrueNorth = true
        }
        #endif
        locationManager.requestWhenInUseAuthorization()
        locationManager.startUpdatingLocation()
        locationManager.startUpdatingHeading()
    }

    func stop() {
        locationManager.stopUpdatingLocation()
        locationManager.stopUpdatingHeading()
        geocoder.cancelGeocode()
    }

    private func reverseGeocodeIfNeeded(for location: CLLocation) {
        guard !geocoder.isGeocoding else { return }
        if let lastLocation = lastGeocodedLocation, let lastDate = lastGeocodeDate {
            let movedFarEnough = location.distance(from: lastLocation) >= geocodeMinDistance
            let waitedLongEnough = Date().timeIntervalSince(lastDate) >= geocodeMinInterval
            guard movedFarEnough || waitedLongEnough else { return }
        }
        lastGeocodedLocation = location
        lastGeocodeDate = Date()
        performReverseGeocoding(for: location)
    }

    private func performReverseGeocoding(for location: CLLocation) {
        geocoder.reverseGeocodeLocation(location) { [weak self] placemarks, error in
            guard let placemark = placemarks?.first, error == nil else {
                // Keep the last good name on a transient failure (offline,
                // throttled); allow an earlier retry next time.
                DispatchQueue.main.async {
                    self?.lastGeocodeDate = nil
                    self?.lastGeocodedLocation = nil
                    if self?.placeName == String(localized: "Unknown Location") {
                        self?.placeNameNeedsInternet = true
                    }
                }
                return
            }

            DispatchQueue.main.async {
                self?.placeNameNeedsInternet = false
                self?.country = placemark.country ?? ""
                self?.administrativeArea = placemark.administrativeArea ?? ""
                self?.subAdministrativeArea = placemark.subAdministrativeArea ?? ""
                self?.locality = placemark.locality ?? ""
                self?.subLocality = placemark.subLocality ?? ""
                self?.thoroughfare = placemark.thoroughfare ?? ""

                var nameParts = [String]()
                if let subLocality = placemark.subLocality, !subLocality.isEmpty {
                    nameParts.append(subLocality)
                }
                if let locality = placemark.locality, !locality.isEmpty {
                    nameParts.append(locality)
                }
                if let subAdministrative = placemark.subAdministrativeArea, !subAdministrative.isEmpty {
                    nameParts.append(subAdministrative)
                }
                if let administrative = placemark.administrativeArea, !administrative.isEmpty {
                    nameParts.append(administrative)
                }
                if let country = placemark.country, !country.isEmpty {
                    nameParts.append(country)
                }

                self?.placeName = nameParts.isEmpty ? String(localized: "Unknown Location") : nameParts.joined(separator: ", ")
            }
        }
    }
}

extension CompassLocationManager: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        let value = HeadingMath.bestHeading(newHeading)
        DispatchQueue.main.async {
            self.headingAccuracy = newHeading.headingAccuracy
            self.isTrueNorth = newHeading.trueHeading >= 0
            self.heading = value
            self.dialRotation = HeadingMath.continuousRotation(from: self.dialRotation, to: -value)
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        DispatchQueue.main.async {
            self.altitude = location.altitude
            self.verticalAccuracy = location.verticalAccuracy
            self.accuracy = location.horizontalAccuracy
            self.coordinates = location.coordinate
            self.reverseGeocodeIfNeeded(for: location)
        }
    }
}
