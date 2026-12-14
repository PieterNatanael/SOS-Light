import SwiftUI

/// One mark on the compass dial: a tick, or a letter for the eight main
/// directions. Drawn in the display's ink on dark glass; north in red, as on
/// a real compass.
struct CompassMarkView: View {
    let degree: Double
    var radius: CGFloat = 120
    @CurrentTheme private var theme

    static let northRed = Color(red: 1.0, green: 0.36, blue: 0.3)

    private var directionText: String {
        switch degree {
        case 0: return "N"
        case 45: return "NE"
        case 90: return "E"
        case 135: return "SE"
        case 180: return "S"
        case 225: return "SW"
        case 270: return "W"
        case 315: return "NW"
        default: return ""
        }
    }

    var body: some View {
        let palette = TactilePalette.idle(theme)
        let ink = BeaconColors.ink(palette)
        let isNorth = degree == 0
        let color = isNorth && !palette.flat ? Self.northRed : ink
        VStack(spacing: 2) {
            if directionText.isEmpty {
                Rectangle()
                    .fill(ink.opacity(0.4))
                    .frame(width: 1.5, height: 8)
            } else {
                Text(directionText)
                    .font(.system(size: directionText.count == 1 ? 17 : 12, weight: .heavy, design: .monospaced))
                    .foregroundColor(color.opacity(directionText.count == 1 ? 1 : 0.8))
                    .shadow(color: palette.flat ? .clear : color.opacity(0.5), radius: 2)
                    .rotationEffect(Angle(degrees: -degree))
                Rectangle()
                    .fill(color)
                    .frame(width: 2, height: directionText.count == 1 ? 12 : 9)
            }
        }
        .offset(y: -radius)
        .rotationEffect(Angle(degrees: degree))
    }
}
