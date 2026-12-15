//
//  StayArrowView.swift
//  SOS Light
//
//  "Point Me Back": an arrow and a distance from where you are to the place
//  saved in Where I'm Staying. It needs only GPS and the compass, so it works
//  with no internet and no data plan.
//
//  The place's position comes from GPS, saved while standing there ("Save
//  This Spot"). Looking an address up would need a connection, and a wrong
//  match would send someone confidently the wrong way.
//
//  The arrow points in a straight line. The screen says so: in a city the
//  streets rarely go that way.
//
//  The saved spot stays on this iPhone, inside the Where I'm Staying details.
//

import SwiftUI
import UIKit
import CoreLocation

extension StayPin {
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    /// "about 10 m", for the notes under the buttons.
    var accuracyText: String {
        String(localized: "about \(StayArrow.distanceText(max(accuracy, 5)))")
    }

    var savedText: String {
        savedAt.formatted(date: .abbreviated, time: .shortened)
    }
}

enum StayArrow {
    /// Closer than this counts as arrived. GPS can't do better in a street.
    static let arrivalDistance: CLLocationDistance = 30
    /// A fix rougher than this gets a note.
    static let roughAccuracy: CLLocationAccuracy = 50
    /// Further than this, the saved place is probably from an earlier trip.
    static let farDistance: CLLocationDistance = 50_000

    /// Rounded the way GPS deserves: to 5 m when close, 10 m further out.
    static func distanceText(_ meters: CLLocationDistance) -> String {
        if meters < 995 {
            let step: Double = meters < 100 ? 5 : 10
            return String(format: "%.0f m", (meters / step).rounded() * step)
        }
        return String(format: meters < 10_000 ? "%.1f km" : "%.0f km", meters / 1000)
    }
}

// MARK: - GPS + compass

/// Runs only while one of the two screens below is open.
final class StayTracker: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()

    @Published private(set) var location: CLLocation?
    /// Which way the top of the phone faces, 0..<360. Nil until known.
    @Published private(set) var heading: Double?
    /// Degrees of possible error; negative means invalid.
    @Published private(set) var headingAccuracy: Double = -1
    /// False on devices without a magnetometer (and in the Simulator).
    @Published private(set) var hasCompass = CLLocationManager.headingAvailable()
    @Published private(set) var authorization: CLAuthorizationStatus

    var isDenied: Bool {
        authorization == .denied || authorization == .restricted
    }

    /// The heading may be off by more than 20°, usually because of nearby
    /// metal, magnets or an uncalibrated compass.
    var isHeadingUnreliable: Bool {
        hasCompass && heading != nil && (headingAccuracy < 0 || headingAccuracy > 20)
    }

    override init() {
        authorization = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.headingFilter = 2
    }

    // Permission is asked for here, when the screen opens, never at launch.
    func start() {
        #if DEBUG
        // The Simulator has no compass: launch with -FakeHeading 90 (and
        // optionally -FakeHeadingAccuracy 40), as for the Compass tab.
        if UserDefaults.standard.object(forKey: "FakeHeading") != nil {
            hasCompass = true
            heading = HeadingMath.normalized(UserDefaults.standard.double(forKey: "FakeHeading"))
            headingAccuracy = UserDefaults.standard.object(forKey: "FakeHeadingAccuracy") != nil
                ? UserDefaults.standard.double(forKey: "FakeHeadingAccuracy") : 5
        }
        #endif
        manager.requestWhenInUseAuthorization()
        manager.startUpdatingLocation()
        manager.startUpdatingHeading()
    }

    func stop() {
        manager.stopUpdatingLocation()
        manager.stopUpdatingHeading()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorization = manager.authorizationStatus
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        // The first fix handed over can be an old cached one. Saving that as
        // "this spot", or measuring from it, would be wrong by a long way.
        guard let latest = locations.last,
              latest.horizontalAccuracy >= 0,
              abs(latest.timestamp.timeIntervalSinceNow) < 15 else { return }
        location = latest
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        heading = HeadingMath.normalized(HeadingMath.bestHeading(newHeading))
        headingAccuracy = newHeading.headingAccuracy
    }

    // No fix yet (indoors, or still starting up). The screens show "finding
    // your position" until one arrives.
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
}

// MARK: - Arrow

struct StayArrowView: View {
    let pin: StayPin
    /// The place's name, if one was typed in.
    let name: String
    @Binding var isPresented: Bool

    @StateObject private var tracker = StayTracker()
    /// Unwrapped (may pass 360 or go negative) so the arrow turns the short way.
    @State private var rotation: Double = 0
    @State private var idleTimerWasDisabled = false

    private var distance: CLLocationDistance? {
        tracker.location?.distance(from: CLLocation(latitude: pin.latitude, longitude: pin.longitude))
    }

    /// Compass direction from here to the place, 0..<360.
    private var bearing: Double? {
        tracker.location.map {
            HeadingMath.normalized(HeadingMath.bearing(from: $0.coordinate, to: pin.coordinate))
        }
    }

    /// Where the arrow points on screen: relative to the way the phone
    /// faces, or to north (up) on a device with no compass.
    private var targetRotation: Double? {
        bearing.map { $0 - (tracker.heading ?? 0) }
    }

    private var isClose: Bool {
        (distance ?? .infinity) < max(StayArrow.arrivalDistance, min(pin.accuracy, 100))
    }

    /// Words for the arrow, so nobody has to judge an angle in sunlight.
    private var turnText: String? {
        guard let bearing, let heading = tracker.heading else { return nil }
        let turn = HeadingMath.turn(from: heading, to: bearing)
        if abs(turn) < 20 { return String(localized: "Straight ahead") }
        if abs(turn) > 150 { return String(localized: "Behind you") }
        return turn > 0 ? String(localized: "To your right") : String(localized: "To your left")
    }

    private var directionText: String? {
        guard let bearing else { return nil }
        let compass = HeadingMath.cardinalWords(bearing)
        if let turnText { return String(localized: "\(turnText), to the \(compass)") }
        return String(localized: "To the \(compass)")
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 18) {
                    HStack {
                        Text("POINT ME BACK")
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

                    if tracker.isDenied {
                        denied
                    } else if let distance, let directionText {
                        guide(distance: distance, directionText: directionText)
                    } else {
                        searching
                    }

                    tip
                }
                .foregroundColor(.white)
                .padding()
            }
        }
        .onChange(of: targetRotation) { target in
            guard let target else { return }
            rotation = HeadingMath.continuousRotation(from: rotation, to: target)
        }
        // Walking with the phone in hand: don't let it lock meanwhile.
        .onAppear {
            idleTimerWasDisabled = UIApplication.shared.isIdleTimerDisabled
            UIApplication.shared.isIdleTimerDisabled = true
            tracker.start()
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = idleTimerWasDisabled
            tracker.stop()
        }
    }

    // MARK: States

    private func guide(distance: CLLocationDistance, directionText: String) -> some View {
        VStack(spacing: 14) {
            if !name.isEmpty {
                Text(name)
                    .font(.title3.bold())
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.35), lineWidth: 2)
                // This close, the direction jumps about with every GPS tick.
                if isClose {
                    Image(systemName: "mappin.and.ellipse")
                        .font(.system(size: 84, weight: .bold))
                } else {
                    Image(systemName: "location.north.fill")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 112, height: 112)
                        .rotationEffect(.degrees(rotation))
                        .animation(.easeInOut(duration: 0.25), value: rotation)
                }
            }
            .frame(width: 216, height: 216)
            .padding(.vertical, 4)
            .accessibilityHidden(true)

            VStack(spacing: 4) {
                Text(isClose ? String(localized: "About here") : StayArrow.distanceText(distance))
                    .font(.system(size: 52, weight: .black, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(isClose ? String(localized: "You are about \(StayArrow.distanceText(max(distance, 5))) from the saved spot. Look around for it.") : directionText)
                    .font(.title3.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)

            ForEach(notes(distance: distance), id: \.self) { note in
                Label(note, systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote)
                    .foregroundColor(.white.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    /// Things that make the arrow less trustworthy right now.
    private func notes(distance: CLLocationDistance) -> [String] {
        var notes: [String] = []
        // No arrow is shown once you are at the spot, so compass trouble
        // no longer matters there.
        if !isClose {
            if !tracker.hasCompass {
                notes.append(String(localized: "This device has no compass, so the arrow can't follow the way you face. Up is north."))
            } else if tracker.isHeadingUnreliable {
                notes.append(String(localized: "The compass may be off. Move away from metal and wave your iPhone in a figure-8."))
            }
        }
        if let accuracy = tracker.location?.horizontalAccuracy, accuracy > StayArrow.roughAccuracy {
            notes.append(String(localized: "GPS is rough here, within about \(StayArrow.distanceText(accuracy)). It improves outdoors, away from tall buildings."))
        }
        if distance > StayArrow.farDistance {
            notes.append(String(localized: "That is a long way. If you have moved somewhere new, save the new spot in Where I'm Staying."))
        }
        return notes
    }

    private var searching: some View {
        VStack(spacing: 14) {
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                .scaleEffect(1.4)
                .padding(.top, 40)
            Text("Finding your position…")
                .font(.title3.bold())
            Text("This can take a minute. Step outside or near a window if it doesn't appear.")
                .font(.subheadline)
                .opacity(0.8)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, 30)
    }

    private var denied: some View {
        VStack(spacing: 14) {
            Image(systemName: "location.slash.fill")
                .font(.system(size: 44, weight: .bold))
                .padding(.top, 30)
            Text("SOS Light can't see your location")
                .font(.title3.bold())
                .multilineTextAlignment(.center)
            Text("The arrow needs it to know where you are. Allow location access for SOS Light in Settings.")
                .font(.subheadline)
                .opacity(0.8)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button(action: StayArrowView.openSettings) {
                Label("Open Settings", systemImage: "gearshape.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.white)
                    .foregroundColor(.black)
                    .cornerRadius(12)
            }
        }
        .padding(.bottom, 10)
    }

    private var tip: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "arrow.triangle.turn.up.right.diamond.fill")
                .font(.system(size: 18, weight: .semibold))
                .frame(width: 26)
            Text("The arrow points in a straight line; streets may not. Follow roads that lead that way and keep to lit, busy ones. It works with no internet. Lock your iPhone between checks to save battery.")
                .font(.subheadline)
                .opacity(0.8)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.08))
        .cornerRadius(12)
    }

    static func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}

// MARK: - Save This Spot

/// A sheet rather than a one-tap save: the fix takes a moment to arrive, and
/// the spot should only be saved on purpose, while standing at the place.
struct StaySpotSaver: View {
    @CurrentTheme private var theme
    @ObservedObject private var store = StayInfoStore.shared
    @StateObject private var tracker = StayTracker()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            Form {
                Group {
                    Section(header: Text("Where you are now"),
                            footer: Text("Do this at the place itself, at the entrance and outdoors if you can. GPS is less exact indoors.")) {
                        status
                    }

                    Section(footer: Text("Saved only on this iPhone. It is used for the Point Me Back arrow and nothing else.")) {
                        Button(store.info.pin == nil ? String(localized: "Save This Spot") : String(localized: "Replace with This Spot"), action: save)
                            .disabled(tracker.location == nil)
                    }

                    if let pin = store.info.pin {
                        Section(header: Text("Saved spot")) {
                            Text("Saved \(pin.savedText), accurate to \(pin.accuracyText).")
                                .font(.subheadline)
                                .foregroundColor(theme.textSecondary)
                            Button("Remove Saved Spot", role: .destructive) {
                                store.info.pin = nil
                                dismiss()
                            }
                        }
                    }
                }
                .themedRows(theme)
            }
            .themedList(theme)
            .navigationTitle(store.info.pin == nil ? String(localized: "Save This Spot") : String(localized: "Update Spot"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .navigationViewStyle(.stack)
        .onAppear { tracker.start() }
        .onDisappear { tracker.stop() }
    }

    @ViewBuilder
    private var status: some View {
        if tracker.isDenied {
            VStack(alignment: .leading, spacing: 6) {
                Label("SOS Light can't see your location", systemImage: "location.slash.fill")
                Text("Allow location access for SOS Light in Settings.")
                    .font(.footnote)
                    .foregroundColor(theme.textSecondary)
            }
            Button("Open Settings", action: StayArrowView.openSettings)
        } else if let location = tracker.location {
            let rough = location.horizontalAccuracy > StayArrow.roughAccuracy
            VStack(alignment: .leading, spacing: 6) {
                Label("Position found", systemImage: "location.fill")
                Text(rough
                     ? String(localized: "Rough: within about \(StayArrow.distanceText(location.horizontalAccuracy)). Step outside for a better fix.")
                     : String(localized: "Accurate to about \(StayArrow.distanceText(max(location.horizontalAccuracy, 5)))."))
                    .font(.footnote)
                    .foregroundColor(theme.textSecondary)
            }
        } else {
            HStack(spacing: 12) {
                ProgressView()
                Text("Finding your position…")
            }
        }
    }

    private func save() {
        guard let location = tracker.location else { return }
        store.info.pin = StayPin(
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude,
            accuracy: location.horizontalAccuracy,
            savedAt: Date()
        )
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        dismiss()
    }
}
