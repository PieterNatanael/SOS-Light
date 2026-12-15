//
//  MapView.swift
//  SOS Light
//
//  Created by Pieter Yoshua Natanael on 29/04/25.
//

import SwiftUI
import MapKit
import CoreLocation
import UserNotifications
import Network

// MARK: - Main Map View

struct MapView: View {
    @Environment(\.deviceIsWide) private var isWide
    @CurrentTheme private var theme
    // Shared singleton so the recorded trail survives this view being
    // unmounted (tab switches, the Location tab's Show Map/Back toggle).
    @ObservedObject private var mapManager = MapManager.shared

    // The region shown on the map
    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 0, longitude: 0),
        span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
    )

    // Flags to handle user interaction
    @State private var isUserDragging = false
    @State private var showingUserLocation = true

    // Bumped only when we want TrailMapView to programmatically move the
    // camera (initial fix, recenter tap). TrailMapView calls setRegion once
    // per bump instead of on every re-render, so it never yanks the map back
    // mid-pan just because unrelated @Published state (GPS ticks, trail
    // updates) re-evaluated this view's body.
    @State private var regionUpdateToken = 0

    @State private var showingClearTrailConfirmation = false
    @State private var showingReplaceTrailConfirmation = false
    @State private var showingTrackingSettings = false

    // Offline, MapKit can still draw tiles it loaded earlier (its own
    // system-managed cache), so the real map stays up by default. This lets
    // the user switch to the plain trail canvas when the map is mostly blank.
    @State private var showTrailOnly = false

    // One-time tip (persisted per device) explaining how to have map areas
    // available before losing signal.
    @AppStorage("MapView.hasDismissedOfflineTip") private var hasDismissedOfflineTip = false

    private var isShowingTrailCanvas: Bool {
        mapManager.isOffline && showTrailOnly
    }

    private var palette: TactilePalette { .idle(theme) }

    /// Behind the device: a shade darker than the look, as on the SOS tab.
    private var backdrop: Color {
        theme.isModern ? theme.background.darker(0.4) : .black
    }

    var body: some View {
        GeometryReader { geometry in
            let compact = geometry.size.height < 640
            // A rugged GPS handheld, the same device as the SOS tab: the map
            // is its screen, with an amber status display and keys below.
            Group {
                if isWide {
                    // Sideways: the map fills the left, readings and keys
                    // stand on the right.
                    HStack(spacing: 20) {
                        mapWindow
                        VStack(spacing: 12) {
                            header
                            statusScreen
                            Spacer(minLength: 0)
                            controlsTray
                        }
                        .frame(width: min(340, geometry.size.width * 0.38))
                    }
                } else {
                    VStack(spacing: compact ? 10 : 12) {
                        header
                        mapWindow
                        statusScreen
                        controlsTray
                    }
                }
            }
            .padding(.horizontal, geometry.size.width < 330 ? 9 : 13)
            .padding(.vertical, compact ? 14 : 18)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .alert("Delete Trail?", isPresented: $showingClearTrailConfirmation) {
            Button("Delete", role: .destructive) {
                mapManager.clearTrail()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes the saved location and the path you've recorded. This can't be undone.")
        }
        .alert("Start a New Trail?", isPresented: $showingReplaceTrailConfirmation) {
            Button("Start New", role: .destructive) {
                mapManager.toggleTrailRecording()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This deletes your previously saved location and recorded path, and starts recording from where you are now. This can't be undone.")
        }
        .sheet(isPresented: $showingTrackingSettings) {
            TrackingSettingsSheet(mapManager: mapManager, isPresented: $showingTrackingSettings)
        }
        .onAppear {
            mapManager.activate()
        }
        // Back online: always return to the real map next time.
        .onChange(of: mapManager.isOffline) { isOffline in
            if !isOffline { showTrailOnly = false }
        }
    }
}

// MARK: - Device parts

private extension MapView {
    var header: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 5) {
                BeaconStamp(text: String(localized: "SOS·Map"), size: 15, palette: palette)
                    .accessibilityLabel("Map")
                    .accessibilityAddTraits(.isHeader)
                // Network light: lit while online; maps you viewed before
                // still show offline, so it's a status, not a warning.
                HStack(spacing: 6) {
                    Circle()
                        .fill(mapManager.isOffline ? Color.clear
                                                   : (palette.flat ? Color.white : Color(red: 0.45, green: 0.85, blue: 0.4)))
                        .overlay(Circle().strokeBorder(palette.label.opacity(mapManager.isOffline ? 0.7 : 0), lineWidth: 1.5))
                        .frame(width: 8, height: 8)
                    BeaconStamp(text: mapManager.isOffline ? String(localized: "Offline") : String(localized: "Online"), size: 10, palette: palette)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(mapManager.isOffline ? String(localized: "Offline, no internet") : String(localized: "Online"))
            }
            Spacer(minLength: 4)
            if mapManager.isOffline {
                cap(showTrailOnly ? "map.fill" : "point.topleft.down.curvedto.point.bottomright.up",
                    isOn: showTrailOnly) {
                    showTrailOnly.toggle()
                }
                .accessibilityLabel(showTrailOnly ? String(localized: "Show map") : String(localized: "Trail only"))
            }
            if !isShowingTrailCanvas {
                cap("location.fill", isOn: showingUserLocation) {
                    if let location = mapManager.lastLocation {
                        region = MKCoordinateRegion(
                            center: location.coordinate,
                            span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
                        )
                        regionUpdateToken += 1
                        showingUserLocation = true
                        isUserDragging = false
                    }
                }
                .accessibilityLabel("My location")
            }
        }
    }

    /// A round cap on the body, as on the SOS tab.
    func cap(_ icon: String, isOn: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .bold))
        }
        .buttonStyle(palette.capStyle(isOn: isOn))
        .frame(width: 42, height: 42)
        .padding(.bottom, palette.depth)
    }

    /// The map, set into the body like a screen.
    var mapWindow: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return ZStack(alignment: .top) {
            if isShowingTrailCanvas {
                OfflineTrailCanvas(
                    trailCoordinates: mapManager.trailCoordinates,
                    currentCoordinate: mapManager.lastLocation?.coordinate
                )
            } else {
                TrailMapView(
                    region: region,
                    regionUpdateToken: regionUpdateToken,
                    trailCoordinates: mapManager.trailCoordinates,
                    onUserDrag: {
                        isUserDragging = true
                        showingUserLocation = false
                    }
                )
                .onReceive(mapManager.$lastLocation) { location in
                    guard let location = location, showingUserLocation else { return }
                    region = MKCoordinateRegion(
                        center: location.coordinate,
                        span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
                    )
                    regionUpdateToken += 1
                }
            }

            VStack(spacing: 8) {
                if mapManager.isOffline && !showTrailOnly {
                    MapNoticeCard(
                        text: String(localized: "No internet. Showing map areas you viewed earlier — blank areas weren't loaded. Your trail and the return arrow still work."),
                        onDismiss: nil
                    )
                } else if !mapManager.isOffline && !hasDismissedOfflineTip {
                    MapNoticeCard(
                        text: String(localized: "Tip: before heading out, browse your route here while you have signal. Areas you view are more likely to stay visible if you lose internet."),
                        onDismiss: { hasDismissedOfflineTip = true }
                    )
                }
                if !mapManager.trailCoordinates.isEmpty {
                    ReturnArrowBadge(
                        rotation: mapManager.arrowRotationToStart,
                        distanceText: mapManager.distanceToStartText
                    )
                }
            }
            .padding(8)

            if mapManager.trailCoordinates.isEmpty, !mapManager.isRecordingTrail,
               mapManager.lastLocation != nil, !isShowingTrailCanvas {
                StartPointHint()
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                    .padding(.bottom, 40)
            }
        }
        .clipShape(shape)
        .overlay(shape.strokeBorder(Color.black.opacity(0.55), lineWidth: 1))
        .padding(5)
        .tactileWell(palette, radius: 18)
        .frame(maxHeight: .infinity)
    }

    /// The amber display: what the trail is doing, in a line or two.
    var statusScreen: some View {
        let recording = mapManager.isRecordingTrail
        let hasTrail = !mapManager.trailCoordinates.isEmpty
        let text: String
        if recording {
            text = mapManager.isBackgroundTrackingActive
                ? String(localized: "Tracking continues in the background. Lock your screen to save battery.")
                : String(localized: "Leaving the app pauses tracking. Switching tabs is fine.")
        } else if hasTrail {
            text = String(localized: "The arrow on the map points back to your saved location.")
        } else {
            text = String(localized: "▼ Press Start trail to save this spot. The arrow on the map leads you back, even offline.")
        }
        return BeaconScreen(palette: palette) {
            VStack(alignment: .leading, spacing: 7) {
                // While recording, the header counts time and distance so it's
                // obvious the trail is running. It refreshes twice a minute.
                TimelineView(.periodic(from: .now, by: 30)) { context in
                    BeaconScreenHeader(title: statusTitle(now: context.date), lit: recording, palette: palette)
                }
                Text(text)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .beaconInk(palette, dim: !recording)
                    .lineLimit(3)
                    .minimumScaleFactor(0.8)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func statusTitle(now: Date) -> String {
        if mapManager.isRecordingTrail {
            var parts = [String(localized: "Recording")]
            if let start = mapManager.trailStartedAt {
                parts.append(Self.elapsedText(from: start, to: now))
            }
            parts.append(Self.distanceText(mapManager.walkedMeters))
            return parts.joined(separator: " · ")
        }
        return mapManager.trailCoordinates.isEmpty ? String(localized: "Ready") : String(localized: "Trail saved")
    }

    static func elapsedText(from start: Date, to now: Date) -> String {
        let minutes = max(0, Int(now.timeIntervalSince(start) / 60))
        return minutes < 60 ? String(localized: "\(minutes) min") : String(localized: "\(minutes / 60) h \(minutes % 60) min")
    }

    static func distanceText(_ meters: CLLocationDistance) -> String {
        meters < 1000 ? "\(Int(meters.rounded())) m" : String(format: "%.1f km", meters / 1000)
    }

    /// Start / Stop trail, settings and delete, in a tray like the SOS tab's keys.
    var controlsTray: some View {
        let recording = mapManager.isRecordingTrail
        return HStack(spacing: 6) {
            Button(action: {
                // Starting a new trail wipes the previous one, so warn
                // first when there's an existing trail to lose.
                if !recording, !mapManager.trailCoordinates.isEmpty {
                    showingReplaceTrailConfirmation = true
                } else {
                    mapManager.toggleTrailRecording()
                }
            }) {
                // The one lit key on this screen: green to start, red to stop,
                // with a small light that blinks while it waits.
                HStack(spacing: 10) {
                    KeyStatusLight(blinking: !recording)
                    Image(systemName: recording ? "stop.fill" : "figure.walk")
                        .font(.system(size: 17, weight: .bold))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(recording ? String(localized: "Stop trail") : String(localized: "Start trail"))
                            .font(.system(size: 17, weight: .heavy, design: .rounded))
                        Text(recording ? String(localized: "Keeps the trail you walked")
                             : (mapManager.trailCoordinates.isEmpty ? String(localized: "Saves this spot · records your way back")
                                                                    : String(localized: "Starts a new trail from here")))
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .opacity(0.85)
                            .lineLimit(2)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                }
                .padding(.horizontal, 8)
            }
            .buttonStyle(BeaconKeyStyle(palette: palette, latched: false,
                                        tint: recording ? Color(red: 0.78, green: 0.16, blue: 0.13)
                                                        : Color(red: 0.13, green: 0.55, blue: 0.27)))
            .frame(height: 58 + (palette.flat ? 0 : BeaconKeyStyle.depth))
            .accessibilityLabel(recording ? String(localized: "Stop trail") : String(localized: "Start trail"))
            .accessibilityHint(recording ? String(localized: "Stops recording. Your saved spot and trail stay on the map.")
                                         : String(localized: "Saves where you are now and records your way back."))
            .frame(maxWidth: .infinity)
            .layoutPriority(1)

            BeaconTrayKey(systemImage: "gearshape.fill", palette: palette, height: 58) {
                showingTrackingSettings = true
            }
            .frame(width: 58)
            .accessibilityLabel("Tracking settings")

            if !mapManager.trailCoordinates.isEmpty {
                BeaconTrayKey(systemImage: "trash.fill", palette: palette, height: 58) {
                    showingClearTrailConfirmation = true
                }
                .frame(width: 58)
                .accessibilityLabel("Delete trail")
            }
        }
        .beaconTray(palette)
    }
}

// MARK: - Key status light

/// A small light on a key: blinks slowly while the key waits to be pressed,
/// stays on while what it started is running.
private struct KeyStatusLight: View {
    var blinking: Bool
    @State private var dim = false

    var body: some View {
        Circle()
            .fill(Color.white)
            .frame(width: 8, height: 8)
            .shadow(color: .white.opacity(0.9), radius: 3)
            .opacity(blinking && dim ? 0.25 : 1)
            .onAppear { pulse() }
            .onChange(of: blinking) { _ in pulse() }
            .accessibilityHidden(true)
    }

    private func pulse() {
        if blinking {
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { dim = true }
        } else {
            withAnimation(.easeOut(duration: 0.2)) { dim = false }
        }
    }
}

// MARK: - Start point hint

/// Before a trail exists: a caption on the map saying the blue dot is where
/// the trail will start, so the empty map reads as "this is where it starts".
private struct StartPointHint: View {
    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(Color(red: 0.0, green: 0.48, blue: 1.0))
                .overlay(Circle().strokeBorder(Color.white, lineWidth: 2))
                .frame(width: 12, height: 12)
            Text("You · your trail starts here")
        }
        .font(.system(size: 12, weight: .bold, design: .rounded))
        .foregroundColor(.white)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Capsule().fill(Color.black.opacity(0.6)))
        .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

// MARK: - Map Notice Card

private struct MapNoticeCard: View {
    @CurrentTheme private var theme
    let text: String
    let onDismiss: (() -> Void)?

    var body: some View {
        let palette = TactilePalette.idle(theme)
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        HStack(alignment: .top, spacing: 10) {
            Text(text)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .beaconInk(palette)
                .fixedSize(horizontal: false, vertical: true)
            if let onDismiss {
                Spacer(minLength: 0)
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.caption.bold())
                        .foregroundColor(BeaconColors.ink(palette).opacity(0.8))
                        .padding(4)
                }
                .accessibilityLabel("Dismiss tip")
            }
        }
        .padding(12)
        .background(shape.fill(Color.black.opacity(0.82)))
        .overlay(shape.strokeBorder(palette.flat ? Color.white.opacity(0.5) : Color.white.opacity(0.12), lineWidth: 1))
    }
}

// MARK: - Tracking Settings Sheet

private struct TrackingSettingsSheet: View {
    @CurrentTheme private var theme
    @ObservedObject var mapManager: MapManager
    @Binding var isPresented: Bool

    var body: some View {
        ZStack {
            theme.backgroundView

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(theme.label(String(localized: "Tracking")))
                        .font(theme.titleFont(30))
                        .tracking(theme.titleTracking)
                        .foregroundColor(.white)

                    VStack(alignment: .leading, spacing: 12) {
                        Toggle(isOn: backgroundToggleBinding) {
                            Text("Keep Tracking in Background")
                                .font(.headline)
                                .foregroundColor(.white)
                        }
                        .toggleStyle(TactileToggleStyle(theme: theme))

                        Text("When on, your trail keeps recording while the screen is locked or you're in another app. This needs \"Always\" location access.\n\nWhen off, tracking pauses as soon as you leave the app and resumes when you come back. Switching tabs inside the app is always fine.\n\nOn long trails, turning this on and locking your screen saves far more battery than leaving the map open, because the display uses much more power than GPS.")
                            .font(.footnote)
                            .foregroundColor(theme.textSecondary)

                        if let warning = permissionWarning {
                            VStack(alignment: .leading, spacing: 10) {
                                Text(warning)
                                    .font(.footnote.weight(.medium))
                                    .foregroundColor(.white)

                                Button(action: openSystemSettings) {
                                    Text("Open Settings")
                                }
                                .buttonStyle(ThemedPrimaryButtonStyle(theme: theme))
                            }
                            .padding()
                            .background(Color.white.opacity(0.1))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.3), lineWidth: 1))
                            .cornerRadius(10)
                        }
                    }
                    .padding()
                    .tactileWell(.idle(theme), radius: theme.cardRadius)

                    Button(action: openSystemSettings) {
                        Label("Check Location Permission in Settings", systemImage: "gearshape")
                    }
                    .buttonStyle(ThemedSecondaryButtonStyle(theme: theme))

                    Button("Close") {
                        isPresented = false
                    }
                    .buttonStyle(ThemedPrimaryButtonStyle(theme: theme))
                }
                .padding()
            }
        }
    }

    // Flipping the toggle on can't force-grant permission — it can only ask.
    // If iOS already consumed the one-shot Always prompt, the toggle stays off
    // and the warning below explains that Settings is the only way through.
    private var backgroundToggleBinding: Binding<Bool> {
        Binding(
            get: { mapManager.isBackgroundTrackingActive },
            set: { wantsOn in
                mapManager.wantsBackgroundTracking = wantsOn
                if wantsOn, mapManager.authorizationStatus != .authorizedAlways {
                    mapManager.requestBackgroundTracking()
                }
            }
        )
    }

    private var permissionWarning: String? {
        guard mapManager.wantsBackgroundTracking else { return nil }
        switch mapManager.authorizationStatus {
        case .authorizedAlways:
            return nil
        case .denied, .restricted:
            return String(localized: "Location access is turned off for SOS Light, so nothing can be tracked. Turn it on in Settings and choose \"Always\" to record in the background.")
        default:
            guard mapManager.needsSettingsForBackground else { return nil }
            return String(localized: "iOS only offers the \"Always\" prompt once. Background tracking stays off until you set Location to \"Always\" in Settings. Until then, tracking pauses whenever you leave the app.")
        }
    }

    private func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}

// MARK: - Return Arrow Badge

private struct ReturnArrowBadge: View {
    @CurrentTheme private var theme
    let rotation: Double
    let distanceText: String

    @State private var isEnlarged = false

    var body: some View {
        let palette = TactilePalette.idle(theme)
        HStack(spacing: isEnlarged ? 14 : 8) {
            Image(systemName: "location.north.fill")
                .font(.system(size: isEnlarged ? 32 : 15, weight: .bold))
                .rotationEffect(.degrees(rotation))
                .animation(.easeInOut, value: rotation)
            if !distanceText.isEmpty {
                Text(distanceText)
                    .font(.system(size: isEnlarged ? 24 : 13, weight: .bold, design: .monospaced))
            }
        }
        .beaconInk(palette)
        .padding(.horizontal, isEnlarged ? 22 : 12)
        .padding(.vertical, isEnlarged ? 16 : 8)
        .background(Capsule().fill(Color.black.opacity(0.85)))
        .overlay(Capsule().strokeBorder(BeaconColors.ink(palette).opacity(0.4), lineWidth: 1))
        .shadow(color: .black.opacity(0.3), radius: 6, x: 0, y: 2)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isEnlarged)
        .onTapGesture {
            isEnlarged.toggle()
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(distanceText.isEmpty ? String(localized: "Way back") : String(localized: "Way back, \(distanceText)"))
        .accessibilityHint("Tap to make it bigger")
    }
}

// MARK: - Offline Trail Canvas
// MapKit tiles need a network connection and MapKit has no supported API to
// pre-download/persist an offline region (Apple's terms also prohibit
// caching tiles for offline use). When there's no connection, this draws the
// same breadcrumb trail on a plain grid instead of real map imagery — it
// only needs GPS, so it works anywhere, at the cost of no roads/terrain.
private struct OfflineTrailCanvas: View {
    let trailCoordinates: [CLLocationCoordinate2D]
    let currentCoordinate: CLLocationCoordinate2D?

    var body: some View {
        GeometryReader { geo in
            let points = projectedPoints(in: geo.size)

            ZStack {
                Color(white: 0.08)

                Canvas { context, size in
                    let spacing: CGFloat = 40

                    var x: CGFloat = 0
                    while x < size.width {
                        context.stroke(
                            Path { path in
                                path.move(to: CGPoint(x: x, y: 0))
                                path.addLine(to: CGPoint(x: x, y: size.height))
                            },
                            with: .color(.white.opacity(0.06))
                        )
                        x += spacing
                    }

                    var y: CGFloat = 0
                    while y < size.height {
                        context.stroke(
                            Path { path in
                                path.move(to: CGPoint(x: 0, y: y))
                                path.addLine(to: CGPoint(x: size.width, y: y))
                            },
                            with: .color(.white.opacity(0.06))
                        )
                        y += spacing
                    }

                    if points.trail.count > 1 {
                        var path = Path()
                        path.move(to: points.trail[0])
                        for point in points.trail.dropFirst() {
                            path.addLine(to: point)
                        }
                        context.stroke(path, with: .color(.white), lineWidth: 3)
                    }

                    if let start = points.trail.first {
                        drawDot(at: start, radius: 7, fill: .white, stroke: .black, in: &context)
                    }

                    if let current = points.current {
                        drawDot(at: current, radius: 6, fill: .blue, stroke: .white, in: &context)
                    }
                }

                if trailCoordinates.isEmpty {
                    Text("No signal — tap \"Save My Location\" to start a trail. It'll show here without needing a connection.")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.6))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }
            }
        }
    }

    private func drawDot(at point: CGPoint, radius: CGFloat, fill: Color, stroke: Color, in context: inout GraphicsContext) {
        let rect = CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2)
        context.fill(Path(ellipseIn: rect), with: .color(fill))
        context.stroke(Path(ellipseIn: rect), with: .color(stroke), lineWidth: 2)
    }

    // Flat equirectangular projection anchored to the first coordinate —
    // accurate enough at trail scale (a few tens of km at most), and avoids
    // pulling in any map SDK just to plot a line.
    private func projectedPoints(in size: CGSize) -> (trail: [CGPoint], current: CGPoint?) {
        var allCoordinates = trailCoordinates
        if let current = currentCoordinate {
            allCoordinates.append(current)
        }
        guard let anchor = allCoordinates.first else { return ([], nil) }

        let metersPerDegreeLat = 111_320.0
        let metersPerDegreeLon = 111_320.0 * cos(anchor.latitude * .pi / 180)

        func meters(for coordinate: CLLocationCoordinate2D) -> CGPoint {
            let x = (coordinate.longitude - anchor.longitude) * metersPerDegreeLon
            let y = (coordinate.latitude - anchor.latitude) * metersPerDegreeLat
            return CGPoint(x: x, y: -y)
        }

        let allMeterPoints = allCoordinates.map(meters)
        let minX = allMeterPoints.map(\.x).min() ?? 0
        let maxX = allMeterPoints.map(\.x).max() ?? 0
        let minY = allMeterPoints.map(\.y).min() ?? 0
        let maxY = allMeterPoints.map(\.y).max() ?? 0

        let padding: CGFloat = 60
        let usableWidth = max(size.width - padding * 2, 1)
        let usableHeight = max(size.height - padding * 2, 1)
        let spanX = max(maxX - minX, 1)
        let spanY = max(maxY - minY, 1)
        let scale = min(usableWidth / spanX, usableHeight / spanY)

        let centerX = (minX + maxX) / 2
        let centerY = (minY + maxY) / 2

        func toCanvas(_ meterPoint: CGPoint) -> CGPoint {
            CGPoint(
                x: size.width / 2 + (meterPoint.x - centerX) * scale,
                y: size.height / 2 + (meterPoint.y - centerY) * scale
            )
        }

        let trailPoints = trailCoordinates.map { toCanvas(meters(for: $0)) }
        let currentPoint = currentCoordinate.map { toCanvas(meters(for: $0)) }
        return (trailPoints, currentPoint)
    }
}

// MARK: - MKMapView wrapper (draws the breadcrumb trail as a polyline)

struct TrailMapView: UIViewRepresentable {
    var region: MKCoordinateRegion
    var regionUpdateToken: Int
    var trailCoordinates: [CLLocationCoordinate2D]
    var onUserDrag: () -> Void

    func makeUIView(context: Context) -> MKMapView {
        let mapView = MKMapView()
        mapView.delegate = context.coordinator
        mapView.showsUserLocation = true
        mapView.setRegion(region, animated: false)
        context.coordinator.lastAppliedToken = regionUpdateToken
        return mapView
    }

    func updateUIView(_ mapView: MKMapView, context: Context) {
        // Only move the camera when the parent explicitly bumped the token
        // (initial fix, recenter tap) — never as a side effect of unrelated
        // @Published state re-rendering this view, which previously yanked
        // the map back to a stale region mid-pan and corrupted its rendering.
        if context.coordinator.lastAppliedToken != regionUpdateToken {
            context.coordinator.isProgrammaticChange = true
            mapView.setRegion(region, animated: true)
            context.coordinator.lastAppliedToken = regionUpdateToken
        }

        // Count alone isn't enough: starting a new 1-point trail after an old
        // 1-point trail keeps the count at 1 and would leave the old start pin.
        let start = trailCoordinates.first
        let startChanged = start?.latitude != context.coordinator.lastDrawnStart?.latitude
            || start?.longitude != context.coordinator.lastDrawnStart?.longitude
        if context.coordinator.lastDrawnTrailCount != trailCoordinates.count || startChanged {
            mapView.removeOverlays(mapView.overlays)
            mapView.removeAnnotations(mapView.annotations.filter { $0 is StartAnnotation })

            if trailCoordinates.count > 1 {
                let polyline = MKPolyline(coordinates: trailCoordinates, count: trailCoordinates.count)
                mapView.addOverlay(polyline)
            }
            if let start = trailCoordinates.first {
                let annotation = StartAnnotation()
                annotation.coordinate = start
                mapView.addAnnotation(annotation)
            }
            context.coordinator.lastDrawnTrailCount = trailCoordinates.count
            context.coordinator.lastDrawnStart = start
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class StartAnnotation: NSObject, MKAnnotation {
        var coordinate = CLLocationCoordinate2D()
    }

    final class Coordinator: NSObject, MKMapViewDelegate {
        var parent: TrailMapView
        var lastAppliedToken = -1
        var lastDrawnTrailCount = 0
        var lastDrawnStart: CLLocationCoordinate2D?
        var isProgrammaticChange = false

        init(_ parent: TrailMapView) {
            self.parent = parent
        }

        func mapView(_ mapView: MKMapView, regionWillChangeAnimated animated: Bool) {
            guard !isProgrammaticChange else { return }
            parent.onUserDrag()
        }

        func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) {
            isProgrammaticChange = false
        }

        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            if let polyline = overlay as? MKPolyline {
                let renderer = MKPolylineRenderer(polyline: polyline)
                renderer.strokeColor = .white
                renderer.lineWidth = 4
                return renderer
            }
            return MKOverlayRenderer(overlay: overlay)
        }

        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            guard annotation is StartAnnotation else { return nil }
            let identifier = "StartPin"
            let view = mapView.dequeueReusableAnnotationView(withIdentifier: identifier) ?? MKAnnotationView(annotation: annotation, reuseIdentifier: identifier)
            view.annotation = annotation
            view.frame = CGRect(x: 0, y: 0, width: 14, height: 14)
            view.backgroundColor = .white
            view.layer.cornerRadius = 7
            view.layer.borderColor = UIColor.black.cgColor
            view.layer.borderWidth = 2
            return view
        }
    }
}

// MARK: - Location + Trail Manager (app-lifetime singleton)

// A singleton (rather than a view-owned @StateObject) so the recorded trail
// and location updates survive MapView being unmounted — e.g. the Location
// tab's "Back" button removes MapView from the hierarchy entirely, and this
// keeps the trail alive until the user explicitly stops or clears it.
class MapManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    static let shared = MapManager()

    private let locationManager = CLLocationManager()
    @Published var lastLocation: CLLocation?

    // Breadcrumb trail: the path walked since "Save My Location" was tapped
    @Published var isRecordingTrail = false
    @Published var trailCoordinates: [CLLocationCoordinate2D] = [] {
        didSet { walkedMeters = Self.pathLength(trailCoordinates) }
    }
    /// How far the trail goes, start to latest point, in metres.
    @Published private(set) var walkedMeters: CLLocationDistance = 0
    /// When the current trail was started (kept across launches).
    @Published private(set) var trailStartedAt: Date? = UserDefaults.standard.object(forKey: MapManager.trailStartedDefaultsKey) as? Date {
        didSet { UserDefaults.standard.set(trailStartedAt, forKey: Self.trailStartedDefaultsKey) }
    }
    private static let trailStartedDefaultsKey = "MapManager.trailStartedAt"

    private static func pathLength(_ points: [CLLocationCoordinate2D]) -> CLLocationDistance {
        guard points.count > 1 else { return 0 }
        var total: CLLocationDistance = 0
        var previous = CLLocation(latitude: points[0].latitude, longitude: points[0].longitude)
        for point in points.dropFirst() {
            let next = CLLocation(latitude: point.latitude, longitude: point.longitude)
            total += next.distance(from: previous)
            previous = next
        }
        return total
    }

    // Bearing/distance from the current location back to the trail's start,
    // so the map can show a small "return arrow" once a trail exists.
    @Published var arrowRotationToStart: Double = 0
    @Published var distanceToStartText: String = ""

    // The user's *preference* for background tracking, persisted across
    // launches. Deliberately separate from the system permission: someone can
    // want it on while iOS has revoked Always access, and we need to tell those
    // two states apart to show the right guidance.
    @Published var wantsBackgroundTracking: Bool = UserDefaults.standard.bool(forKey: MapManager.wantsBackgroundDefaultsKey) {
        didSet {
            UserDefaults.standard.set(wantsBackgroundTracking, forKey: Self.wantsBackgroundDefaultsKey)
            applyBackgroundTrackingState()
        }
    }
    @Published var authorizationStatus: CLAuthorizationStatus

    // True only when the user wants it AND iOS actually granted Always.
    var isBackgroundTrackingActive: Bool {
        wantsBackgroundTracking && authorizationStatus == .authorizedAlways && Self.supportsBackgroundLocation
    }

    // iOS shows the Always prompt only once per install. After that,
    // requestAlwaysAuthorization() silently does nothing, so the only way back
    // is the Settings app — this tells the UI which of the two to offer.
    var needsSettingsForBackground: Bool {
        hasRequestedAlways && authorizationStatus != .authorizedAlways
    }

    private var hasRequestedAlways: Bool {
        get { UserDefaults.standard.bool(forKey: Self.hasRequestedAlwaysDefaultsKey) }
        set { UserDefaults.standard.set(newValue, forKey: Self.hasRequestedAlwaysDefaultsKey) }
    }

    // Drives the offline fallback: MapKit tiles need a connection, so when
    // this is true MapView swaps to drawing the trail on a plain canvas
    // instead (see OfflineTrailCanvas above).
    @Published var isOffline = false
    private let networkMonitor = NWPathMonitor()
    private let networkMonitorQueue = DispatchQueue(label: "MapManager.NetworkMonitor")

    // Minimum movement before a point joins the trail. Shared with
    // CLLocationManager.distanceFilter so the OS does the same filtering.
    private let trailMinimumPointDistance: CLLocationDistance = 5

    private var isHeadingActive = false
    private var isForeground = true

    // The singleton is otherwise created only when the Location tab opens, so
    // a trail that was recording when the app was closed wouldn't resume (and
    // its reminder wouldn't re-arm) until the user visited that tab. Called at
    // launch; does nothing — and asks for no permission — unless a trail was
    // actually recording.
    static func resumeRecordingIfNeeded() {
        guard UserDefaults.standard.bool(forKey: isRecordingDefaultsKey) else { return }
        _ = shared
    }

    override init() {
        authorizationStatus = locationManager.authorizationStatus
        super.init()
        locationManager.delegate = self
        // Ten-meter accuracy is plenty for a walking trail and draws
        // noticeably less power than kCLLocationAccuracyBest over a multi-hour
        // session. distanceFilter matches the 5m threshold appendTrailPoint
        // already enforces, so CoreLocation filters small movements in the OS
        // instead of waking the app once a second to discard them.
        locationManager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
        locationManager.distanceFilter = trailMinimumPointDistance
        // Heading powers the return-arrow badge, which only exists once a
        // trail is recorded and is only visible in the foreground, so it's
        // started on demand rather than for the whole app lifetime.
        locationManager.headingFilter = 5

        loadPersistedTrail()
        applyBackgroundTrackingState()

        // Location permission + updates start in activate(), not here: the
        // singleton is created as soon as SwiftUI builds the Location tab's
        // views at launch, which would show the prompt over the SOS screen.
        // A trail still recording from last session activates right away.
        if isRecordingTrail {
            activate()
        }

        networkMonitor.pathUpdateHandler = { [weak self] path in
            DispatchQueue.main.async {
                #if DEBUG
                // Launch with `-Debug.forceOffline YES` to test offline layouts.
                if UserDefaults.standard.bool(forKey: "Debug.forceOffline") {
                    self?.isOffline = true
                    return
                }
                #endif
                self?.isOffline = path.status != .satisfied
            }
        }
        networkMonitor.start(queue: networkMonitorQueue)

        let center = NotificationCenter.default
        center.addObserver(
            self,
            selector: #selector(handleDidEnterBackground),
            name: UIApplication.didEnterBackgroundNotification,
            object: nil
        )
        center.addObserver(
            self,
            selector: #selector(handleWillEnterForeground),
            name: UIApplication.willEnterForegroundNotification,
            object: nil
        )
    }

    deinit {
        networkMonitor.cancel()
        NotificationCenter.default.removeObserver(self)
    }

    private var isActivated = false

    // Called when the map is shown (and at launch if a trail was recording).
    // Safe to call repeatedly.
    func activate() {
        guard !isActivated else { return }
        isActivated = true
        locationManager.requestWhenInUseAuthorization()
        locationManager.startUpdatingLocation()
        updateHeadingUpdates()
    }

    @objc private func handleDidEnterBackground() {
        isForeground = false
        updateHeadingUpdates()
        // The throttle may be holding unsaved points; make sure they survive
        // the app being suspended or killed while backgrounded.
        flushPendingTrailSave()
    }

    @objc private func handleWillEnterForeground() {
        isForeground = true
        updateHeadingUpdates()
    }

    // Heading only matters for the on-screen return arrow, so run the
    // magnetometer only when there's a trail to point at and the UI is visible.
    private func updateHeadingUpdates() {
        let shouldRun = isForeground && !trailCoordinates.isEmpty
        guard shouldRun != isHeadingActive else { return }
        isHeadingActive = shouldRun
        if shouldRun {
            locationManager.startUpdatingHeading()
        } else {
            locationManager.stopUpdatingHeading()
        }
    }

    // Called when the user switches the background-tracking toggle on.
    // Actual background delivery only turns on once iOS grants Always access
    // (see locationManagerDidChangeAuthorization below) — this just kicks
    // off that permission request.
    func requestBackgroundTracking() {
        hasRequestedAlways = true
        locationManager.requestAlwaysAuthorization()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        applyBackgroundTrackingState()
    }

    private func applyBackgroundTrackingState() {
        guard Self.supportsBackgroundLocation else { return }
        let enabled = isBackgroundTrackingActive
        locationManager.allowsBackgroundLocationUpdates = enabled
        locationManager.pausesLocationUpdatesAutomatically = !enabled
    }

    // Setting allowsBackgroundLocationUpdates when the app hasn't declared the
    // "location" background mode is a hard crash, not a soft failure — so gate
    // on the Info.plist actually declaring it rather than trusting the build
    // config. Without this, a plist regression bricks the Location tab for any
    // user who already granted Always access.
    private static var supportsBackgroundLocation: Bool {
        let modes = Bundle.main.object(forInfoDictionaryKey: "UIBackgroundModes") as? [String]
        return modes?.contains("location") ?? false
    }

    // Delegate method to receive location updates
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        lastLocation = location
        if isRecordingTrail {
            appendTrailPoint(location.coordinate)
        }
        updateDistanceToStart()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        guard let userCoordinate = lastLocation?.coordinate,
              let start = trailCoordinates.first else { return }
        let bearingToStart = bearing(from: userCoordinate, to: start)
        arrowRotationToStart = HeadingMath.continuousRotation(
            from: arrowRotationToStart,
            to: bearingToStart - HeadingMath.bestHeading(newHeading)
        )
    }

    func toggleTrailRecording() {
        isRecordingTrail.toggle()
        if isRecordingTrail {
            trailCoordinates.removeAll()
            trailStartedAt = Date()
            if let location = lastLocation {
                trailCoordinates.append(location.coordinate)
            }
            scheduleTrackingReminder()
        } else {
            cancelTrackingReminder()
        }
        updateDistanceToStart()
        updateHeadingUpdates()
        persistTrail()
    }

    func clearTrail() {
        isRecordingTrail = false
        trailCoordinates.removeAll()
        trailStartedAt = nil
        distanceToStartText = ""
        cancelTrackingReminder()
        updateHeadingUpdates()
        persistTrail()
    }

    // MARK: Reminder notification
    // A repeating local notification so a trail left recording for hours
    // doesn't just quietly keep growing unnoticed — cancelled the moment the
    // user stops or clears the trail.

    private static let trackingReminderIdentifier = "MapManager.trackingReminder"

    private func scheduleTrackingReminder() {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { return }
            let content = UNMutableNotificationContent()
            content.title = String(localized: "Still Tracking Your Location")
            content.body = String(localized: "SOS Light has been recording your path for a while. Open the app to check your trail or stop tracking.")
            content.sound = .default

            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3600, repeats: true)
            let request = UNNotificationRequest(
                identifier: Self.trackingReminderIdentifier,
                content: content,
                trigger: trigger
            )
            center.add(request)
        }
    }

    private func cancelTrackingReminder() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [Self.trackingReminderIdentifier])
        center.removeDeliveredNotifications(withIdentifiers: [Self.trackingReminderIdentifier])
    }

    // Only add a point once the user has moved a few meters, so the line
    // doesn't jitter from GPS noise while standing still.
    private func appendTrailPoint(_ coordinate: CLLocationCoordinate2D) {
        if let last = trailCoordinates.last {
            let lastLocation = CLLocation(latitude: last.latitude, longitude: last.longitude)
            let newLocation = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
            guard lastLocation.distance(from: newLocation) > trailMinimumPointDistance else { return }
        }
        trailCoordinates.append(coordinate)
        persistTrailThrottled()
    }

    // MARK: Persistence
    // Saved to UserDefaults so the trail survives an app relaunch or phone
    // restart — it only goes away when the user taps Stop+delete, or Clear.

    private struct PersistedTrailPoint: Codable {
        let latitude: Double
        let longitude: Double
    }

    private static let trailDefaultsKey = "MapManager.trailCoordinates"
    private static let isRecordingDefaultsKey = "MapManager.isRecordingTrail"
    fileprivate static let wantsBackgroundDefaultsKey = "MapManager.wantsBackgroundTracking"
    private static let hasRequestedAlwaysDefaultsKey = "MapManager.hasRequestedAlways"

    // Encoding the whole array costs O(n), so saving on every appended point
    // makes a long session O(n²) — thousands of points over a multi-hour trail
    // turns into a steadily worsening CPU and battery cost. Coalesce instead:
    // save at most once per interval, and always flush on the events that
    // actually matter (stop, clear, backgrounding).
    private static let trailSaveInterval: TimeInterval = 30
    private var pendingTrailSave: DispatchWorkItem?
    private var lastTrailSaveDate: Date?

    private func persistTrailThrottled() {
        let now = Date()
        if let last = lastTrailSaveDate, now.timeIntervalSince(last) < Self.trailSaveInterval {
            guard pendingTrailSave == nil else { return }
            let delay = Self.trailSaveInterval - now.timeIntervalSince(last)
            let work = DispatchWorkItem { [weak self] in
                self?.pendingTrailSave = nil
                self?.persistTrail()
            }
            pendingTrailSave = work
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
            return
        }
        persistTrail()
    }

    private func flushPendingTrailSave() {
        guard pendingTrailSave != nil else { return }
        pendingTrailSave?.cancel()
        pendingTrailSave = nil
        persistTrail()
    }

    private func persistTrail() {
        pendingTrailSave?.cancel()
        pendingTrailSave = nil
        lastTrailSaveDate = Date()

        let points = trailCoordinates.map { PersistedTrailPoint(latitude: $0.latitude, longitude: $0.longitude) }
        let defaults = UserDefaults.standard
        if let data = try? JSONEncoder().encode(points) {
            defaults.set(data, forKey: Self.trailDefaultsKey)
        }
        defaults.set(isRecordingTrail, forKey: Self.isRecordingDefaultsKey)
    }

    private func loadPersistedTrail() {
        let defaults = UserDefaults.standard
        guard let data = defaults.data(forKey: Self.trailDefaultsKey),
              let points = try? JSONDecoder().decode([PersistedTrailPoint].self, from: data) else { return }
        trailCoordinates = points.map { CLLocationCoordinate2D(latitude: $0.latitude, longitude: $0.longitude) }
        isRecordingTrail = defaults.bool(forKey: Self.isRecordingDefaultsKey)
        // Re-arm the reminder if a trail was still recording when the app was
        // last closed — the identifier is the same, so this just resets the
        // 1-hour countdown rather than creating a duplicate.
        if isRecordingTrail {
            scheduleTrackingReminder()
        }
    }

    private func updateDistanceToStart() {
        guard let userLocation = lastLocation, let start = trailCoordinates.first else {
            distanceToStartText = ""
            return
        }
        let distance = userLocation.distance(from: CLLocation(latitude: start.latitude, longitude: start.longitude))
        distanceToStartText = distance < 1000
            ? String(format: "%.0f m", distance)
            : String(format: "%.1f km", distance / 1000)
    }

    private func bearing(from: CLLocationCoordinate2D, to: CLLocationCoordinate2D) -> Double {
        let fromLat = from.latitude * .pi / 180
        let fromLon = from.longitude * .pi / 180
        let toLat = to.latitude * .pi / 180
        let toLon = to.longitude * .pi / 180

        let dLon = toLon - fromLon
        let y = sin(dLon) * cos(toLat)
        let x = cos(fromLat) * sin(toLat) - sin(fromLat) * cos(toLat) * cos(dLon)
        return atan2(y, x) * 180 / .pi
    }
}

// MARK: - Preview

struct MapView_Previews: PreviewProvider {
    static var previews: some View {
        MapView()
    }
}
