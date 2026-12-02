import SwiftUI
import CoreLocation

struct CompassView: View {
    @CurrentTheme private var theme
    @StateObject private var locationManager = CompassLocationManager()
    @State private var isCopied = false

    var body: some View {
        ZStack {
            theme.backgroundView

            ScrollView {
                VStack(spacing: 18) {
                    Text(theme.label("Compass"))
                        .font(theme.titleFont(34))
                        .tracking(theme.titleTracking)
                        .foregroundColor(.white)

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

                    Text("Current Heading: \(Int(locationManager.heading.rounded()) % 360)°")
                        .font(.headline)
                        .foregroundColor(.white.opacity(0.9))

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Image(systemName: "mappin.circle")
                            Text(locationManager.placeName)
                                .fontWeight(.bold)
                        }

                        HStack {
                            Image(systemName: "arrow.up.and.down.circle")
                            Text("Altitude: \(String(format: "%.1f", locationManager.altitude)) m")
                        }

                        if let coords = locationManager.coordinates {
                            HStack {
                                Image(systemName: "map")
                                Text("Coordinates:")
                                Text(coordinatesString(coords))
                                    .fontWeight(.bold)
                            }
                        }

                        HStack {
                            Image(systemName: "location.circle")
                            Text("Accuracy: \(String(format: "%.1f", locationManager.accuracy)) m")
                                .foregroundColor(accuracyColor)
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

                    Button(action: {
                        copyLocationInformation()
                    }) {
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
                }
                .padding(.horizontal, 18)
                .padding(.vertical)
            }
        }
        .onAppear { locationManager.start() }
        .onDisappear { locationManager.stop() }
    }

    private func coordinatesString(_ coordinate: CLLocationCoordinate2D) -> String {
        String(format: "%.6f, %.6f", coordinate.latitude, coordinate.longitude)
    }

    private func copyLocationInformation() {
        guard let coords = locationManager.coordinates else { return }
        let timestampFormatter = DateFormatter()
        timestampFormatter.dateStyle = .medium
        timestampFormatter.timeStyle = .medium
        let timestamp = timestampFormatter.string(from: Date())

        let locationInfo = """
        Date & Time: \(timestamp)
        Location: \(locationManager.placeName)
        Heading: \(Int(locationManager.heading))°
        Altitude: \(String(format: "%.1f", locationManager.altitude)) m
        Coordinates: \(coordinatesString(coords))
        Accuracy: \(String(format: "%.1f", locationManager.accuracy)) m

        Detailed Location:
        Country: \(locationManager.country)
        Administrative Area: \(locationManager.administrativeArea)
        Sub-Administrative Area: \(locationManager.subAdministrativeArea)
        Locality: \(locationManager.locality)
        Sub-Locality: \(locationManager.subLocality)
        Thoroughfare: \(locationManager.thoroughfare)
        """

        UIPasteboard.general.string = locationInfo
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
