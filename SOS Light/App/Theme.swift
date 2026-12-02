//
//  Theme.swift
//  SOS Light
//
//  App-wide look. "Classic" is the original high-contrast black & white.
//  "Midnight" is a softer, music-app-inspired dark look: layered near-black
//  surfaces, one mint accent, rounded cards, sentence-case labels.
//
//  Safety rule: themes only change how the app looks while it is NOT
//  signalling. While SOS is broadcasting the screen still flashes pure
//  white/black, and rescue-facing screens (Tell Rescuers, For Responders)
//  stay pure black & white in every look.
//
//  Any view reads the current look with `@CurrentTheme private var theme`.
//  It is backed by UserDefaults, so every screen, sheet and tab updates
//  together the moment the look changes in Settings.
//

import SwiftUI

enum AppLook: String, CaseIterable, Identifiable {
    case classic
    case midnight
    case ocean
    case forest
    case twilight

    static let storageKey = "App.look"
    var id: String { rawValue }

    var name: String {
        switch self {
        case .classic: return "Classic"
        case .midnight: return "Midnight"
        case .ocean: return "Ocean"
        case .forest: return "Forest"
        case .twilight: return "Twilight"
        }
    }

    /// Thank-you extras for Supporters. Classic and Midnight are free.
    var requiresSupporter: Bool {
        switch self {
        case .classic, .midnight: return false
        case .ocean, .forest, .twilight: return true
        }
    }

    var subtitle: String {
        switch self {
        case .classic: return "High-contrast black and white"
        case .midnight: return "Soft dark layers with a mint accent"
        case .ocean: return "Calm navy with seafoam"
        case .forest: return "Deep pine with sage"
        case .twilight: return "Dusky indigo with lavender"
        }
    }
}

struct Theme {
    let look: AppLook

    /// Every look except Classic shares the modern styling (filled cards,
    /// pills, sentence case); they differ only in colour.
    var isModern: Bool { look != .classic }

    // MARK: Colours

    private struct Palette {
        let background, surface, elevated, secondary, accent, onAccent: UInt32
    }

    private var palette: Palette? {
        switch look {
        case .classic: return nil
        case .midnight: return Palette(background: 0x121212, surface: 0x1F1F1F, elevated: 0x2A2A2A, secondary: 0xB3B3B3, accent: 0x2EE59D, onAccent: 0x05281A)
        case .ocean: return Palette(background: 0x0B1E2D, surface: 0x12304A, elevated: 0x16354F, secondary: 0xA9BCCB, accent: 0x5EEAD4, onAccent: 0x053B34)
        case .forest: return Palette(background: 0x0F1F1A, surface: 0x1A2E27, elevated: 0x22392F, secondary: 0xAFC4B9, accent: 0x9BE3B8, onAccent: 0x0E3A22)
        case .twilight: return Palette(background: 0x171433, surface: 0x241F4A, elevated: 0x2C275A, secondary: 0xBDB6DE, accent: 0xB9A8FF, onAccent: 0x2A1F66)
        }
    }

    var background: Color { palette.map { Color(hex: $0.background) } ?? .black }
    var surface: Color { palette.map { Color(hex: $0.surface) } ?? Color.white.opacity(0.06) }
    var elevated: Color { palette.map { Color(hex: $0.elevated) } ?? Color.white.opacity(0.12) }
    var border: Color { isModern ? Color.clear : Color.white.opacity(0.25) }
    var textPrimary: Color { .white }
    var textSecondary: Color { palette.map { Color(hex: $0.secondary) } ?? Color.white.opacity(0.72) }
    var accent: Color { palette.map { Color(hex: $0.accent) } ?? .white }
    var onAccent: Color { palette.map { Color(hex: $0.onAccent) } ?? .black }

    var cardRadius: CGFloat { isModern ? 10 : 12 }

    // MARK: Type

    // Classic shouts in rounded black capitals; Midnight speaks in sentence case.
    func label(_ text: String) -> String {
        isModern ? text : text.uppercased()
    }

    func titleFont(_ size: CGFloat) -> Font {
        isModern
            ? .system(size: size, weight: .bold, design: .default)
            : .system(size: size, weight: .black, design: .rounded)
    }

    var titleTracking: CGFloat { isModern ? 0 : 1.5 }

    func buttonFont(_ size: CGFloat) -> Font {
        .system(size: size, weight: .bold, design: isModern ? .default : .rounded)
    }

    // MARK: Backgrounds

    @ViewBuilder
    var backgroundView: some View {
        if isModern {
            background.ignoresSafeArea()
        } else {
            LinearGradient(colors: [Color.black, Color(white: 0.08)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
        }
    }
}

// MARK: - Reading the theme

@propertyWrapper
struct CurrentTheme: DynamicProperty {
    @AppStorage(AppLook.storageKey) private var look: AppLook = .classic
    @AppStorage(SubscriptionManager.supporterDefaultsKey) private var isSupporter = false

    // A Supporter look falls back to Midnight if support ends.
    var wrappedValue: Theme {
        Theme(look: look.requiresSupporter && !isSupporter ? .midnight : look)
    }
}

// MARK: - Reusable styles

extension View {
    /// Card surface: filled in Midnight, outlined glass in Classic.
    func themedCard(_ theme: Theme, padding: CGFloat = 16) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(theme.surface)
            .overlay(
                RoundedRectangle(cornerRadius: theme.cardRadius)
                    .stroke(theme.border, lineWidth: 1)
            )
            .cornerRadius(theme.cardRadius)
    }
}

/// Main call to action: white in Classic, mint pill in Midnight.
struct ThemedPrimaryButtonStyle: ButtonStyle {
    let theme: Theme

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(theme.buttonFont(17))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .padding(.horizontal)
            .background(theme.accent)
            .foregroundColor(theme.onAccent)
            .clipShape(RoundedRectangle(cornerRadius: theme.isModern ? 26 : 12, style: .continuous))
            .opacity(configuration.isPressed ? 0.8 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

/// Secondary action: outlined in Classic, grey pill in Midnight.
struct ThemedSecondaryButtonStyle: ButtonStyle {
    let theme: Theme

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(theme.buttonFont(16))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .padding(.horizontal)
            .background(theme.isModern ? theme.elevated : Color.clear)
            .foregroundColor(theme.textPrimary)
            .overlay(
                RoundedRectangle(cornerRadius: theme.isModern ? 26 : 12, style: .continuous)
                    .stroke(theme.isModern ? Color.clear : Color.white.opacity(0.8), lineWidth: 1.5)
            )
            .clipShape(RoundedRectangle(cornerRadius: theme.isModern ? 26 : 12, style: .continuous))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

extension View {
    /// TextEditor paints an opaque system background on iOS 16+, which made
    /// white diary text invisible on a white box. Hide it so the card shows.
    @ViewBuilder
    func clearTextEditorBackground() -> some View {
        if #available(iOS 16.0, *) {
            self.scrollContentBackground(.hidden).background(Color.clear)
        } else {
            self.background(Color.clear)
        }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
