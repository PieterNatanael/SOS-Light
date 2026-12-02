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

    static let storageKey = "App.look"
    var id: String { rawValue }

    var name: String {
        switch self {
        case .classic: return "Classic"
        case .midnight: return "Midnight"
        }
    }

    var subtitle: String {
        switch self {
        case .classic: return "High-contrast black and white"
        case .midnight: return "Soft dark layers with a mint accent"
        }
    }
}

struct Theme {
    let look: AppLook

    var isMidnight: Bool { look == .midnight }

    // MARK: Colours

    var background: Color { isMidnight ? Color(hex: 0x121212) : .black }
    var surface: Color { isMidnight ? Color(hex: 0x1F1F1F) : Color.white.opacity(0.06) }
    var elevated: Color { isMidnight ? Color(hex: 0x2A2A2A) : Color.white.opacity(0.12) }
    var border: Color { isMidnight ? Color.clear : Color.white.opacity(0.25) }
    var textPrimary: Color { .white }
    var textSecondary: Color { isMidnight ? Color(hex: 0xB3B3B3) : Color.white.opacity(0.72) }
    var accent: Color { isMidnight ? Color(hex: 0x2EE59D) : .white }
    var onAccent: Color { isMidnight ? Color(hex: 0x05281A) : .black }

    var cardRadius: CGFloat { isMidnight ? 10 : 12 }

    // MARK: Type

    // Classic shouts in rounded black capitals; Midnight speaks in sentence case.
    func label(_ text: String) -> String {
        isMidnight ? text : text.uppercased()
    }

    func titleFont(_ size: CGFloat) -> Font {
        isMidnight
            ? .system(size: size, weight: .bold, design: .default)
            : .system(size: size, weight: .black, design: .rounded)
    }

    var titleTracking: CGFloat { isMidnight ? 0 : 1.5 }

    func buttonFont(_ size: CGFloat) -> Font {
        .system(size: size, weight: .bold, design: isMidnight ? .default : .rounded)
    }

    // MARK: Backgrounds

    @ViewBuilder
    var backgroundView: some View {
        if isMidnight {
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
    var wrappedValue: Theme { Theme(look: look) }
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
            .clipShape(RoundedRectangle(cornerRadius: theme.isMidnight ? 26 : 12, style: .continuous))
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
            .background(theme.isMidnight ? theme.elevated : Color.clear)
            .foregroundColor(theme.textPrimary)
            .overlay(
                RoundedRectangle(cornerRadius: theme.isMidnight ? 26 : 12, style: .continuous)
                    .stroke(theme.isMidnight ? Color.clear : Color.white.opacity(0.8), lineWidth: 1.5)
            )
            .clipShape(RoundedRectangle(cornerRadius: theme.isMidnight ? 26 : 12, style: .continuous))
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
