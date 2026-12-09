//
//  Theme.swift
//  SOS Light
//
//  App-wide look. "Classic" is the original high-contrast black & white.
//  The other looks are "materials" (Graphite, Moss, Harbor, Clay): moulded,
//  device-like colours for the tactile SOS controls, with matching cards,
//  sentence-case labels and one accent. Graphite is the default.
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
    case graphite
    case classic
    case moss
    case harbor
    case clay

    static let storageKey = "App.look"
    /// For everyone who never picked a look.
    static let standard: AppLook = .graphite
    var id: String { rawValue }

    var name: String {
        switch self {
        case .graphite: return "Graphite"
        case .classic: return "Classic"
        case .moss: return "Moss"
        case .harbor: return "Harbor"
        case .clay: return "Clay"
        }
    }

    /// Thank-you extras for Supporters. Graphite and Classic are free.
    var requiresSupporter: Bool {
        switch self {
        case .graphite, .classic: return false
        case .moss, .harbor, .clay: return true
        }
    }

    var subtitle: String {
        switch self {
        case .graphite: return "Dark grey with a lime accent"
        case .classic: return "High-contrast black and white"
        case .moss: return "Olive green with mustard"
        case .harbor: return "Deep navy with amber"
        case .clay: return "Terracotta with cream"
        }
    }

    /// Version 3.33 and earlier had Midnight, Ocean, Forest and Twilight.
    /// Move a saved choice to the closest material once, at launch; anything
    /// unknown is cleared so the default (Graphite) applies.
    static func migrateLegacyChoice() {
        let defaults = UserDefaults.standard
        guard let raw = defaults.string(forKey: storageKey), AppLook(rawValue: raw) == nil else { return }
        let replacements: [String: AppLook] = [
            "midnight": .graphite, "ocean": .harbor, "forest": .moss, "twilight": .harbor
        ]
        if let look = replacements[raw] {
            defaults.set(look.rawValue, forKey: storageKey)
        } else {
            defaults.removeObject(forKey: storageKey)
        }
    }
}

struct Theme {
    let look: AppLook

    /// Every look except Classic shares the modern styling (tactile
    /// controls, filled cards, sentence case); they differ only in colour.
    var isModern: Bool { look != .classic }

    // MARK: Colours

    // Colours come from the buttonstyle tactile materials. Cards (surface)
    // sit a little darker than the background, like recessed panels.
    // `accent` is used for text and icons too, so it is always readable on
    // the background (4.5:1 or better); `ring` is the "on" colour of caps
    // and the torch switch, which only needs to stand out as a shape.
    // Clay's background is deeper than the buttonstyle original so white
    // and secondary text stay readable.
    private struct Palette {
        let background, surface, elevated, secondary, accent, onAccent: UInt32
        // Tactile SOS controls
        let well, cap, key, shutter, onShutter, ring: UInt32
    }

    private var palette: Palette? {
        switch look {
        case .classic: return nil
        case .graphite: return Palette(
            background: 0x2B2D2F, surface: 0x232527, elevated: 0x393C3F, secondary: 0xB9BCC0, accent: 0xB8E23C, onAccent: 0x1F2A05,
            well: 0x1B1C1E, cap: 0x25272A, key: 0x111213, shutter: 0xECECEC, onShutter: 0x1B1C1E, ring: 0xB8E23C)
        case .moss: return Palette(
            background: 0x3E5A2B, surface: 0x34502A, elevated: 0x4C6B38, secondary: 0xCBD5BE, accent: 0xE6C56A, onAccent: 0x2A2A1C,
            well: 0x2B4120, cap: 0x2F4A23, key: 0x1D1F1C, shutter: 0xE6C56A, onShutter: 0x2A2A1C, ring: 0xE0642A)
        case .harbor: return Palette(
            background: 0x1F3A5A, surface: 0x1A3250, elevated: 0x2A4A6E, secondary: 0xB7C4D3, accent: 0xF2A93B, onAccent: 0x3A2405,
            well: 0x142A44, cap: 0x18304C, key: 0x0E1826, shutter: 0xECE4CF, onShutter: 0x142A44, ring: 0xF2A93B)
        case .clay: return Palette(
            background: 0x9C4A27, surface: 0x86401F, elevated: 0xA9552F, secondary: 0xFFE2D0, accent: 0xFFE7BE, onAccent: 0x3A1C0F,
            well: 0x6F321A, cap: 0x8A3D1E, key: 0x3A1C0F, shutter: 0xF1D7A4, onShutter: 0x3A1C0F, ring: 0xFFE7BE)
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

    // Tactile SOS controls (Classic draws them flat instead).
    var well: Color { palette.map { Color(hex: $0.well) } ?? Color.white.opacity(0.06) }
    var cap: Color { palette.map { Color(hex: $0.cap) } ?? .black }
    var key: Color { palette.map { Color(hex: $0.key) } ?? .black }
    var shutter: Color { palette.map { Color(hex: $0.shutter) } ?? .white }
    var onShutter: Color { palette.map { Color(hex: $0.onShutter) } ?? .black }
    var ring: Color { palette.map { Color(hex: $0.ring) } ?? .white }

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
    @AppStorage(AppLook.storageKey) private var look: AppLook = AppLook.standard
    @AppStorage(SubscriptionManager.supporterDefaultsKey) private var isSupporter = false

    // A Supporter look falls back to the default if support ends.
    var wrappedValue: Theme {
        Theme(look: look.requiresSupporter && !isSupporter ? AppLook.standard : look)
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
