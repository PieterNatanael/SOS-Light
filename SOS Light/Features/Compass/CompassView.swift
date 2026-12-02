import SwiftUI
import CoreLocation

struct CompassView: View {
    @CurrentTheme private var theme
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
        ZStack {
            theme.backgroundView

            ScrollView {
                VStack(spacing: 16) {
                    Text(theme.label("Compass"))
                        .font(theme.titleFont(34))
                        .tracking(theme.titleTracking)
                        .foregroundColor(.white)

                    dial

                    headingReadout

                    if !locationManager.hasHeading {
                        notice(icon: "exclamationmark.circle",
                               title: "No compass on this device",
                               text: "Your coordinates below still work.",
                               color: theme.textSecondary)
                    } else if locationManager.isHeadingUnreliable {
                        notice(icon: "exclamationmark.triangle.fill",
                               title: "Compass may be off",
                               text: "Move away from cars, metal and other phones, then wave your iPhone in a figure-8 a few times.",
                               color: .orange)
                    }

                    if locationManager.hasHeading {
                        holdCard
                    }

                    locationCard

                    Button(action: copyLocationInformation) {
                        HStack {
                            Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                            Text(isCopied ? "Copied!" : "Copy Location Details")
                        }
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(theme.accent)
                        .foregroundColor(theme.onAccent)
                        .cornerRadius(12)
                    }
                    .disabled(locationManager.coordinates == nil)
                    .opacity(locationManager.coordinates == nil ? 0.5 : 1)
                }
                .padding(.horizontal, 18)
                .padding(.vertical)
            }
        }
        .onAppear {
            locationManager.start()
            updateCourse()
        }
        .onDisappear { locationManager.stop() }
        .onChange(of: locationManager.heading) { _ in updateCourse() }
        .onChange(of: heldBearing) { _ in updateCourse() }
    }

    // MARK: - Dial

    private var dial: some View {
        ZStack {
            // The dial turns opposite to the heading so "N" keeps
            // pointing at real north while the phone rotates.
            ZStack {
                Circle()
                    .stroke(theme.border, lineWidth: 1)
                    .frame(width: 250, height: 250)

                ForEach(0..<360, id: \.self) { degree in
                    if degree % 15 == 0 {
                        CompassMarkView(degree: Double(degree))
                    }
                }

                Circle()
                    .stroke(Color.white.opacity(0.45), lineWidth: 2)
                    .frame(width: 260, height: 260)

                // The held direction, fixed to the dial like a bezel marker.
                if isHolding {
                    Image(systemName: "arrowtriangle.down.fill")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(isOnCourse ? theme.accent : .orange)
                        .offset(y: -146)
                        .rotationEffect(Angle(degrees: heldBearing))
                }
            }
            .rotationEffect(Angle(degrees: locationManager.dialRotation))
            .animation(.easeOut(duration: 0.3), value: locationManager.dialRotation)

            // Fixed arrow: the direction the phone is facing.
            Image(systemName: "location.north.fill")
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 100, height: 100)
                .foregroundColor(.white)
        }
        .frame(width: 310, height: 310)
        .accessibilityHidden(true)
    }

    private var headingReadout: some View {
        let heading = HeadingMath.normalized(locationManager.heading.rounded())
        return VStack(spacing: 4) {
            if locationManager.hasHeading {
                Text("\(Int(heading) % 360)° \(HeadingMath.cardinal(heading))")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text(locationManager.isTrueNorth ? "Facing · true north" : "Facing · magnetic north")
                    .font(.caption)
                    .foregroundColor(theme.textSecondary)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(locationManager.hasHeading
            ? "Heading \(Int(heading) % 360) degrees, \(HeadingMath.cardinalWords(heading))"
            : "No compass on this device")
    }

    // MARK: - Hold a direction

    private var holdCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            if isHolding {
                let turn = HeadingMath.turn(from: locationManager.heading, to: heldBearing)
                HStack(spacing: 12) {
                    Image(systemName: guidanceIcon(turn))
                        .font(.system(size: 30, weight: .bold))
                        .foregroundColor(isOnCourse ? theme.accent : .white)
                        .frame(width: 40)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(guidanceText(turn))
                            .font(.title3.weight(.bold))
                            .foregroundColor(isOnCourse ? theme.accent : .white)
                        Text("Holding \(Int(heldBearing.rounded()) % 360)° \(HeadingMath.cardinal(heldBearing))")
                            .font(.subheadline)
                            .foregroundColor(theme.textSecondary)
                    }
                }
                .accessibilityElement(children: .combine)

                HStack(spacing: 10) {
                    Button {
                        heldBearing = HeadingMath.normalized(heldBearing + 180)
                    } label: {
                        Label("Go Back", systemImage: "arrow.uturn.backward")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(theme.elevated)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                    }
                    .accessibilityHint("Turns the held direction around, to walk back the way you came")

                    Button {
                        heldBearing = -1
                    } label: {
                        Label("Stop", systemImage: "xmark")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(theme.elevated)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                    }
                }
            } else {
                Button {
                    heldBearing = HeadingMath.normalized(locationManager.heading.rounded())
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                } label: {
                    Label("Hold This Direction", systemImage: "scope")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(theme.elevated)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                }
                Text("Lost people often walk in circles. Face where you want to go and tap. SOS Light tells you when you drift off course.")
                    .font(.caption)
                    .foregroundColor(theme.textSecondary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.surface)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.border, lineWidth: 1))
        .cornerRadius(12)
    }

    private func guidanceText(_ turn: Double) -> String {
        if isOnCourse { return "On course" }
        let amount = Int(abs(turn).rounded())
        if amount >= 150 { return "Turn around" }
        return turn > 0 ? "Turn right \(amount)°" : "Turn left \(amount)°"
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

    // MARK: - Location details

    private var locationCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let coords = locationManager.coordinates {
                HStack(alignment: .top) {
                    Image(systemName: "mappin.circle")
                    if locationManager.placeNameNeedsInternet {
                        Text("Place name needs internet. Your coordinates below still work.")
                            .foregroundColor(theme.textSecondary)
                    } else {
                        Text(locationManager.placeName)
                            .fontWeight(.bold)
                    }
                }

                HStack(alignment: .top) {
                    Image(systemName: "map")
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Coordinates")
                            .font(.caption)
                            .foregroundColor(theme.textSecondary)
                        Text(coordinatesString(coords))
                            .fontWeight(.bold)
                            .textSelection(.enabled)
                    }
                }

                HStack {
                    Image(systemName: "location.circle")
                    Text("Accuracy: ±\(lengthString(locationManager.accuracy))")
                        .foregroundColor(accuracyColor)
                }

                if locationManager.verticalAccuracy >= 0 {
                    HStack {
                        Image(systemName: "arrow.up.and.down.circle")
                        Text("Altitude: \(lengthString(locationManager.altitude))")
                    }
                }
            } else {
                HStack(spacing: 10) {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    Text("Finding GPS… Open sky helps.")
                }
            }
        }
        .foregroundColor(.white)
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(theme.border, lineWidth: 1)
        )
        .cornerRadius(12)
    }

    private func notice(icon: String, title: String, text: String, color: Color) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(color)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .foregroundColor(.white)
                Text(text)
                    .font(.subheadline)
                    .foregroundColor(theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(color.opacity(0.12))
        .cornerRadius(12)
        .accessibilityElement(children: .combine)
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

        var lines = ["Date & Time: \(timestampFormatter.string(from: Date()))"]
        if !locationManager.placeNameNeedsInternet, locationManager.placeName != "Unknown Location" {
            lines.append("Location: \(locationManager.placeName)")
        }
        lines.append("Coordinates: \(coordinatesString(coords))")
        lines.append("Accuracy: ±\(lengthString(locationManager.accuracy))")
        if locationManager.verticalAccuracy >= 0 {
            lines.append("Altitude: \(lengthString(locationManager.altitude))")
        }
        if locationManager.hasHeading {
            let heading = HeadingMath.normalized(locationManager.heading.rounded())
            lines.append("Facing: \(Int(heading) % 360)° \(HeadingMath.cardinal(heading))")
        }
        lines.append(String(format: "Map: https://maps.google.com/?q=%.6f,%.6f", coords.latitude, coords.longitude))

        UIPasteboard.general.string = lines.joined(separator: "\n")
        isCopied = true

        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            isCopied = false
        }
    }

    private var accuracyColor: Color {
        switch locationManager.accuracy {
        case ..<0:
            return .white.opacity(0.55)
        case 0..<10:
            return .white
        case 10..<50:
            return .white.opacity(0.8)
        default:
            return .white.opacity(0.55)
        }
    }
}

struct CompassView_Previews: PreviewProvider {
    static var previews: some View {
        CompassView()
    }
}
