import SwiftUI
import CoreLocation

struct CompassView: View {
    @CurrentTheme private var theme
    @Environment(\.deviceIsWide) private var isWide
    @StateObject private var locationManager = CompassLocationManager()
    @State private var isCopied = false

    /// The direction the person chose to keep walking in; -1 when none.
    /// Stored so it survives switching tabs.
    @AppStorage("Compass.heldBearing") private var heldBearing: Double = -1
    @State private var isOnCourse = false

    /// Within this many degrees counts as on course. Leaving needs a bit more,
    /// so small wobbles don't flicker the message or repeat the haptic.
    private let onCourseWithin = 10.0
    private let offCourseBeyond = 15.0

    private var isHolding: Bool { heldBearing >= 0 }

    var body: some View {
        ScrollView {
            // A rugged field compass, the same device as the SOS tab: a lens
            // dial, readings on amber displays, and keys in dark trays.
            Group {
                if isWide {
                    // Sideways: the dial on the left, readings and keys on
                    // the right.
                    HStack(alignment: .top, spacing: 26) {
                        VStack(spacing: 14) {
                            header
                            dial
                                .padding(.vertical, 4)
                        }
                        .frame(maxWidth: .infinity)
                        VStack(spacing: 14) {
                            headingScreen
                            if locationManager.hasHeading {
                                holdTray
                            }
                            locationScreen
                            copyKey
                        }
                        .frame(maxWidth: .infinity)
                    }
                } else {
                    VStack(spacing: 14) {
                        header
                        dial
                            .padding(.vertical, 4)
                        headingScreen
                        if locationManager.hasHeading {
                            holdTray
                        }
                        locationScreen
                        copyKey
                    }
                }
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 18)
            .frame(maxWidth: .infinity)
        }
        .onAppear {
            locationManager.start()
            updateCourse()
        }
        .onDisappear { locationManager.stop() }
        .onChange(of: locationManager.heading) { _ in updateCourse() }
        .onChange(of: heldBearing) { _ in updateCourse() }
    }

    private var palette: TactilePalette { .idle(theme) }

    /// Behind the device: a shade darker than the look, as on the SOS tab.
    private var backdrop: Color {
        theme.isModern ? theme.background.darker(0.4) : .black
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 5) {
                BeaconStamp(text: String(localized: "SOS·Compass", comment: "Stamp on the device; SOS is the brand"), size: 15, palette: palette)
                    .accessibilityLabel("Compass")
                    .accessibilityAddTraits(.isHeader)
                BeaconStamp(text: !locationManager.hasHeading ? String(localized: "No sensor")
                                  : (locationManager.isTrueNorth ? String(localized: "True north") : String(localized: "Magnetic north")),
                            size: 10, palette: palette)
                    .opacity(0.8)
            }
            Spacer(minLength: 4)
        }
    }

    // MARK: - Dial

    /// The lens: a dark bezel and silver ring around dark glass. The card of
    /// marks turns so N keeps pointing at real north; the arrow stays put,
    /// showing where the phone faces.
    private var dial: some View {
        let size: CGFloat = 272
        let ink = BeaconColors.ink(palette)
        return ZStack {
            if palette.flat {
                Circle().strokeBorder(palette.outline, lineWidth: 2)
                Circle().strokeBorder(palette.outline.opacity(0.4), lineWidth: 1).padding(size * 0.07)
            } else {
                Circle()
                    .fill(LinearGradient(colors: [Color(white: 0.24), Color(white: 0.06)],
                                         startPoint: .top, endPoint: .bottom))
                    .shadow(color: Color.black.opacity(0.45), radius: 8, x: 0, y: 5)
                Circle()
                    .strokeBorder(LinearGradient(colors: [Color(white: 0.9), Color(white: 0.5), Color(white: 0.78)],
                                                 startPoint: .top, endPoint: .bottom), lineWidth: size * 0.03)
                    .padding(size * 0.045)
                Circle()
                    .fill(RadialGradient(colors: [Color(white: 0.13), Color(white: 0.03)],
                                         center: .center, startRadius: 0, endRadius: size * 0.42))
                    .padding(size * 0.075)
            }

            // The card of marks, turning against the heading.
            ZStack {
                Circle()
                    .strokeBorder(ink.opacity(0.12), lineWidth: 1)
                    .frame(width: size * 0.5, height: size * 0.5)
                ForEach(0..<360, id: \.self) { degree in
                    if degree % 15 == 0 {
                        CompassMarkView(degree: Double(degree), radius: size * 0.36)
                    }
                }
                // The held direction, fixed to the card like a bezel marker.
                if isHolding {
                    Image(systemName: "arrowtriangle.down.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(isOnCourse ? palette.accent : .orange)
                        .offset(y: -size * 0.455)
                        .rotationEffect(Angle(degrees: heldBearing))
                }
            }
            .rotationEffect(Angle(degrees: locationManager.dialRotation))
            .animation(.easeOut(duration: 0.3), value: locationManager.dialRotation)

            // Lubber line: the fixed mark the heading is read against.
            Capsule()
                .fill(palette.flat ? Color.white : palette.main)
                .frame(width: 4, height: 16)
                .offset(y: -size * 0.455)

            // Fixed arrow: the direction the phone is facing.
            Image(systemName: "location.north.fill")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: size * 0.26, height: size * 0.26)
                .foregroundColor(palette.flat ? .white : palette.main)
                .shadow(color: palette.flat ? .clear : Color.black.opacity(0.6), radius: 0, x: 0, y: 3)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    // MARK: - Heading display

    private var headingScreen: some View {
        let heading = HeadingMath.normalized(locationManager.heading.rounded())
        return BeaconScreen(palette: palette) {
            VStack(alignment: .leading, spacing: 8) {
                if !locationManager.hasHeading {
                    BeaconScreenHeader(title: String(localized: "No compass on this device"), lit: false, palette: palette)
                    Text("Your coordinates below still work.")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .beaconInk(palette, dim: true)
                } else {
                    BeaconScreenHeader(title: String(localized: "Facing"),
                                       trailing: locationManager.isTrueNorth ? String(localized: "True N") : String(localized: "Magnetic N"),
                                       palette: palette)
                    Text("\(Int(heading) % 360)° \(HeadingMath.cardinal(heading))")
                        .font(.system(size: 34, weight: .bold, design: .monospaced))
                        .beaconInk(palette)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    if isHolding {
                        let turn = HeadingMath.turn(from: locationManager.heading, to: heldBearing)
                        HStack(spacing: 8) {
                            Image(systemName: guidanceIcon(turn))
                                .font(.system(size: 18, weight: .bold))
                            VStack(alignment: .leading, spacing: 1) {
                                Text(guidanceText(turn))
                                    .font(.system(size: 17, weight: .bold, design: .rounded))
                                Text("Holding \(Int(heldBearing.rounded()) % 360)° \(HeadingMath.cardinal(heldBearing))")
                                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                    .opacity(0.7)
                            }
                        }
                        .foregroundColor(isOnCourse ? palette.accent : BeaconColors.ink(palette))
                    }
                    if locationManager.isHeadingUnreliable {
                        Label("Compass may be off. Move away from cars, metal and other phones, then wave your iPhone in a figure-8.",
                              systemImage: "exclamationmark.triangle.fill")
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundColor(.orange)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(headingAccessibility)
    }

    private var headingAccessibility: String {
        guard locationManager.hasHeading else { return String(localized: "No compass on this device. Your coordinates below still work.") }
        let heading = HeadingMath.normalized(locationManager.heading.rounded())
        var text = String(localized: "Heading \(Int(heading) % 360) degrees, \(HeadingMath.cardinalWords(heading))")
        if isHolding {
            text += ". " + guidanceText(HeadingMath.turn(from: locationManager.heading, to: heldBearing))
        }
        if locationManager.isHeadingUnreliable { text += ". " + String(localized: "Compass may be off.") }
        return text
    }

    // MARK: - Hold a direction

    private var holdTray: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                if isHolding {
                    BeaconTrayKey(systemImage: "arrow.uturn.backward", title: String(localized: "Go back"), palette: palette) {
                        heldBearing = HeadingMath.normalized(heldBearing + 180)
                    }
                    .accessibilityHint("Turns the held direction around, to walk back the way you came")
                    BeaconTrayKey(systemImage: "xmark", title: String(localized: "Stop"), palette: palette) {
                        heldBearing = -1
                    }
                } else {
                    BeaconTrayKey(systemImage: "scope", title: String(localized: "Hold this direction"), palette: palette) {
                        heldBearing = HeadingMath.normalized(locationManager.heading.rounded())
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    }
                }
            }
            .beaconTray(palette)
            if !isHolding {
                Text("Lost people often walk in circles. Face where you want to go and tap. SOS Light tells you when you drift off course.")
                    .font(.caption)
                    .foregroundColor(palette.label.opacity(0.8))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 2)
            }
        }
    }

    // MARK: - Position

    private var locationScreen: some View {
        BeaconScreen(palette: palette) {
            VStack(alignment: .leading, spacing: 8) {
                if let coords = locationManager.coordinates {
                    BeaconScreenHeader(title: String(localized: "Position"),
                                       trailing: "±\(lengthString(locationManager.accuracy))",
                                       palette: palette)
                    Text(coordinatesString(coords))
                        .font(.system(size: 19, weight: .bold, design: .monospaced))
                        .beaconInk(palette)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .textSelection(.enabled)
                    Text(locationManager.placeNameNeedsInternet
                         ? String(localized: "Place name needs internet. Your coordinates still work.")
                         : locationManager.placeName)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .beaconInk(palette, dim: true)
                        .fixedSize(horizontal: false, vertical: true)
                    if locationManager.verticalAccuracy >= 0 {
                        Text("ALT \(lengthString(locationManager.altitude))")
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                            .beaconInk(palette, dim: true)
                    }
                } else {
                    BeaconScreenHeader(title: String(localized: "Position"), lit: false, palette: palette)
                    HStack(spacing: 10) {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: BeaconColors.ink(palette)))
                        Text("Finding GPS… Open sky helps.")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .beaconInk(palette)
                    }
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var copyKey: some View {
        BeaconTrayKey(systemImage: isCopied ? "checkmark" : "doc.on.doc",
                      title: isCopied ? String(localized: "Copied!") : String(localized: "Copy location details"),
                      palette: palette, latched: isCopied,
                      enabled: locationManager.coordinates != nil) {
            copyLocationInformation()
        }
        .beaconTray(palette)
    }

    private func guidanceText(_ turn: Double) -> String {
        if isOnCourse { return String(localized: "On course") }
        let amount = Int(abs(turn).rounded())
        if amount >= 150 { return String(localized: "Turn around") }
        return turn > 0 ? String(localized: "Turn right \(amount)°") : String(localized: "Turn left \(amount)°")
    }

    private func guidanceIcon(_ turn: Double) -> String {
        if isOnCourse { return "checkmark.circle.fill" }
        if abs(turn) >= 150 { return "arrow.uturn.down" }
        return turn > 0 ? "arrow.turn.up.right" : "arrow.turn.up.left"
    }

    private func updateCourse() {
        guard isHolding else {
            isOnCourse = false
            return
        }
        let off = abs(HeadingMath.turn(from: locationManager.heading, to: heldBearing))
        let nowOnCourse = isOnCourse ? off <= offCourseBeyond : off <= onCourseWithin
        if nowOnCourse && !isOnCourse {
            // A gentle tap when you're back on course, so you can glance less.
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
        isOnCourse = nowOnCourse
    }

    private func coordinatesString(_ coordinate: CLLocationCoordinate2D) -> String {
        String(format: "%.6f, %.6f", coordinate.latitude, coordinate.longitude)
    }

    /// Metres, or feet where the region uses imperial units.
    private func lengthString(_ meters: Double) -> String {
        if Locale.current.usesMetricSystem {
            return "\(Int(meters.rounded())) m"
        }
        return "\(Int((meters * 3.28084).rounded())) ft"
    }

    private func copyLocationInformation() {
        guard let coords = locationManager.coordinates else { return }
        let timestampFormatter = DateFormatter()
        timestampFormatter.dateStyle = .medium
        timestampFormatter.timeStyle = .medium

        var lines = [String(localized: "Date & Time: \(timestampFormatter.string(from: Date()))")]
        if !locationManager.placeNameNeedsInternet, locationManager.placeName != String(localized: "Unknown Location") {
            lines.append(String(localized: "Location: \(locationManager.placeName)"))
        }
        lines.append(String(localized: "Coordinates: \(coordinatesString(coords))"))
        lines.append(String(localized: "Accuracy: ±\(lengthString(locationManager.accuracy))"))
        if locationManager.verticalAccuracy >= 0 {
            lines.append(String(localized: "Altitude: \(lengthString(locationManager.altitude))"))
        }
        if locationManager.hasHeading {
            let heading = HeadingMath.normalized(locationManager.heading.rounded())
            lines.append(String(localized: "Facing: \(Int(heading) % 360)° \(HeadingMath.cardinal(heading))"))
        }
        lines.append(String(localized: "Map: \(String(format: "https://maps.google.com/?q=%.6f,%.6f", coords.latitude, coords.longitude))"))

        UIPasteboard.general.string = lines.joined(separator: "\n")
        isCopied = true

        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            isCopied = false
        }
    }
}

struct CompassView_Previews: PreviewProvider {
    static var previews: some View {
        CompassView()
    }
}
