import CoreLocation

final class DirectionLocationHandler: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let locationManager = CLLocationManager()

    private var savedLocation: CLLocationCoordinate2D?
    @Published var arrowRotation: Double = 0.0
    @Published var distanceText: String = "--"

    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.headingFilter = 1
    }

    // Permission is requested here, not in init: SwiftUI builds every tab's
    // views at launch, so asking in init popped the prompt on the SOS screen.
    func start() {
        locationManager.requestWhenInUseAuthorization()
        locationManager.startUpdatingLocation()
        locationManager.startUpdatingHeading()
    }

    func stop() {
        locationManager.stopUpdatingLocation()
        locationManager.stopUpdatingHeading()
    }

    func saveCurrentLocation() {
        if let loc = locationManager.location?.coordinate {
            savedLocation = loc
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        guard let userLoc = locationManager.location?.coordinate,
              let targetLoc = savedLocation else { return }

        let bearingToTarget = getBearing(from: userLoc, to: targetLoc)
        let heading = HeadingMath.bestHeading(newHeading)
        arrowRotation = HeadingMath.continuousRotation(from: arrowRotation, to: bearingToTarget - heading)
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        updateDistance()
    }

    private func updateDistance() {
        guard let userLoc = locationManager.location,
              let target = savedLocation else {
            distanceText = "--"
            return
        }

        let distance = userLoc.distance(from: CLLocation(latitude: target.latitude, longitude: target.longitude))
        if distance < 1000 {
            distanceText = String(format: String(localized: "%.0f meters"), distance)
        } else {
            distanceText = String(format: String(localized: "%.2f km"), distance / 1000)
        }
    }

    private func getBearing(from: CLLocationCoordinate2D, to: CLLocationCoordinate2D) -> Double {
        let fromLat = degreesToRadians(from.latitude)
        let fromLon = degreesToRadians(from.longitude)
        let toLat = degreesToRadians(to.latitude)
        let toLon = degreesToRadians(to.longitude)

        let dLon = toLon - fromLon
        let y = sin(dLon) * cos(toLat)
        let x = cos(fromLat) * sin(toLat) - sin(fromLat) * cos(toLat) * cos(dLon)
        let radiansBearing = atan2(y, x)
        return radiansToDegrees(radiansBearing)
    }

    private func degreesToRadians(_ degrees: Double) -> Double {
        degrees * .pi / 180.0
    }

    private func radiansToDegrees(_ radians: Double) -> Double {
        radians * 180.0 / .pi
    }
}
