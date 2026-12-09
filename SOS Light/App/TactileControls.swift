//
//  TactileControls.swift
//  SOS Light
//
//  Physical-feeling controls for the SOS screen: raised caps that sink when
//  pressed, recessed pockets they sit in, and a plain on/off switch.
//  The modern looks (Midnight, Ocean, Forest, Twilight) get the moulded,
//  raised version in their own colours. Classic and the broadcasting screen
//  get the same shapes drawn flat and outlined, so the high-contrast
//  black/white signal is never softened.
//
//  Written for iOS 15: no gradients-from-colour, inner shadows or colour
//  mixing APIs that need newer systems.
//

import SwiftUI
import UIKit

// MARK: - Palette

struct TactilePalette {
    var body: Color          // screen background
    var wellFill: Color      // recessed pocket
    var wellStroke: Color    // pocket outline (flat looks)
    var cap: Color           // round icon caps
    var capSide: Color       // darker side under a cap
    var key: Color           // square keys
    var keySide: Color
    var main: Color          // the big SOS button
    var mainSide: Color
    var mainText: Color
    var glyph: Color         // icons and text on caps
    var label: Color         // labels under the controls
    var accent: Color        // "on" ring / fill, switch track
    var onAccent: Color      // icon on an accent fill
    var outline: Color       // cap outline (flat looks)
    var flat: Bool           // outlined, no depth

    var depth: CGFloat { flat ? 0 : 5 }

    /// Idle screen in the current look.
    static func idle(_ theme: Theme) -> TactilePalette {
        guard theme.isModern else {
            return TactilePalette(
                body: theme.background, wellFill: Color.white.opacity(0.06), wellStroke: Color.white.opacity(0.18),
                cap: .black, capSide: .clear, key: .black, keySide: .clear,
                main: .white, mainSide: .clear, mainText: .black,
                glyph: .white, label: Color.white.opacity(0.75),
                accent: .white, onAccent: .black, outline: Color.white.opacity(0.6), flat: true)
        }
        return TactilePalette(
            body: theme.background, wellFill: theme.background.darker(0.4), wellStroke: .clear,
            cap: theme.elevated, capSide: theme.elevated.darker(0.5),
            key: theme.surface, keySide: theme.surface.darker(0.55),
            main: theme.accent, mainSide: theme.accent.darker(0.45), mainText: theme.onAccent,
            glyph: theme.textPrimary, label: theme.textSecondary,
            accent: theme.accent, onAccent: theme.onAccent, outline: .clear, flat: false)
    }

    /// While SOS broadcasts the screen itself is the signal: pure white or
    /// black, with everything drawn in the opposite colour.
    static func broadcasting(onWhite: Bool) -> TactilePalette {
        let fg: Color = onWhite ? .black : .white
        let bg: Color = onWhite ? .white : .black
        return TactilePalette(
            body: bg, wellFill: .clear, wellStroke: fg.opacity(0.3),
            cap: .clear, capSide: .clear, key: .clear, keySide: .clear,
            main: fg, mainSide: .clear, mainText: bg,
            glyph: fg, label: fg.opacity(0.8),
            accent: fg, onAccent: bg, outline: fg.opacity(0.7), flat: true)
    }

    func capStyle(isOn: Bool = false) -> TactileButtonStyle<Circle> {
        TactileButtonStyle(shape: Circle(), face: cap, side: capSide, glyph: glyph, isOn: isOn,
                           accent: accent, onAccent: onAccent, outline: outline, flat: flat, depth: depth)
    }

    func keyStyle(isOn: Bool = false) -> TactileButtonStyle<RoundedRectangle> {
        TactileButtonStyle(shape: RoundedRectangle(cornerRadius: 16, style: .continuous),
                           face: key, side: keySide, glyph: glyph, isOn: isOn,
                           accent: accent, onAccent: onAccent, outline: outline, flat: flat, depth: depth,
                           fillsWhenOn: true)
    }

    /// `dimmed`: Low Power while broadcasting. An outlined button, so no big
    /// bright area keeps the display busy.
    func mainStyle(dimmed: Bool) -> TactileButtonStyle<Circle> {
        TactileButtonStyle(shape: Circle(),
                           face: dimmed ? .black : main, side: mainSide,
                           glyph: dimmed ? .white : mainText,
                           accent: accent, onAccent: onAccent,
                           outline: dimmed ? .white : .clear,
                           flat: flat || dimmed, depth: flat || dimmed ? 0 : 8,
                           haptic: .heavy)
    }
}

// MARK: - Raised button

/// A cap sitting on a darker "side". Pressing slides the cap down most of
/// the depth, so the side almost disappears. Flat looks draw an outline and
/// shrink a little instead. Reserve `depth` points below it in the layout.
struct TactileButtonStyle<S: InsettableShape>: ButtonStyle {
    var shape: S
    var face: Color
    var side: Color
    var glyph: Color
    var isOn = false
    var accent: Color
    var onAccent: Color
    var outline: Color = .clear
    var flat = false
    var depth: CGFloat = 5
    /// Keys show "on" (e.g. an overdue trip) as a filled face, not a ring.
    var fillsWhenOn = false
    var haptic: UIImpactFeedbackGenerator.FeedbackStyle = .light

    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed
        return Group {
            if flat {
                configuration.label
                    .foregroundColor(isOn ? onAccent : glyph)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(shape.fill(isOn ? accent : face))
                    .overlay(shape.strokeBorder(outline, lineWidth: 1.5))
                    .contentShape(shape)
                    .scaleEffect(down ? 0.95 : 1)
                    .opacity(down ? 0.8 : 1)
            } else {
                let filled = isOn && fillsWhenOn
                configuration.label
                    .foregroundColor(filled ? onAccent : (isOn ? accent : glyph))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(
                        shape
                            .fill(filled ? accent : face)
                            // moulded plastic: soft top highlight, bottom shade
                            .overlay(shape.strokeBorder(
                                LinearGradient(colors: [Color.white.opacity(0.28), .clear, Color.black.opacity(0.2)],
                                               startPoint: .top, endPoint: .bottom),
                                lineWidth: 1.5))
                            .overlay(
                                shape.inset(by: 4)
                                    .strokeBorder(accent, lineWidth: 3)
                                    .opacity(isOn && !fillsWhenOn ? 1 : 0)
                            )
                    )
                    .offset(y: down ? depth * 0.8 : 0)
                    .background(
                        shape
                            .fill(filled ? accent.darker(0.45) : side)
                            .offset(y: depth)
                            .shadow(color: Color.black.opacity(down ? 0.25 : 0.45),
                                    radius: down ? 2 : 6, x: 0, y: down ? depth * 0.4 : depth + 3)
                    )
                    .contentShape(shape)
            }
        }
        .animation(.spring(response: 0.15, dampingFraction: 0.55), value: down)
        .onChange(of: down) { isDown in
            if isDown { UIImpactFeedbackGenerator(style: haptic).impactOccurred() }
        }
    }
}

// MARK: - Pocket

/// A recessed pocket that controls sit in.
struct TactileWell: ViewModifier {
    var palette: TactilePalette
    var radius: CGFloat = 22

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return content.background(
            shape
                .fill(palette.wellFill)
                .overlay(
                    // dark top edge + light bottom lip reads as "pressed in"
                    shape.strokeBorder(
                        LinearGradient(colors: palette.flat
                                       ? [palette.wellStroke, palette.wellStroke]
                                       : [Color.black.opacity(0.5), .clear, Color.white.opacity(0.1)],
                                       startPoint: .top, endPoint: .bottom),
                        lineWidth: palette.flat ? 1 : 2)
                )
        )
    }
}

extension View {
    func tactileWell(_ palette: TactilePalette, radius: CGFloat = 22) -> some View {
        modifier(TactileWell(palette: palette, radius: radius))
    }
}

// MARK: - On/off switch

/// A plain horizontal switch: the track lights up in the accent colour and a
/// round knob slides across with a little bounce.
struct TactileSwitch: View {
    var isOn: Bool
    var symbol: String
    var palette: TactilePalette
    var width: CGFloat = 76
    var height: CGFloat = 44
    var action: () -> Void

    var body: some View {
        let pad: CGFloat = 4
        let knob = height - pad * 2
        let travel = width - knob - pad * 2
        Button {
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
            action()
        } label: {
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(isOn ? palette.accent : (palette.flat ? Color.clear : palette.wellFill.darker(0.3)))
                    .overlay(
                        Capsule().strokeBorder(
                            palette.flat
                                ? AnyShapeStyle(palette.outline)
                                : AnyShapeStyle(LinearGradient(colors: [Color.black.opacity(0.45), .clear, Color.white.opacity(0.12)],
                                                               startPoint: .top, endPoint: .bottom)),
                            lineWidth: palette.flat ? 1.5 : 2)
                    )
                ZStack {
                    if !palette.flat {
                        Circle().fill(palette.capSide).offset(y: 2.5)
                    }
                    Circle()
                        .fill(palette.flat ? (isOn ? palette.onAccent : palette.body) : palette.cap)
                        .overlay(Circle().strokeBorder(
                            palette.flat ? palette.outline
                                         : Color.white.opacity(0.22),
                            lineWidth: palette.flat ? (isOn ? 0 : 1.5) : 1))
                    Image(systemName: symbol)
                        .font(.system(size: knob * 0.42, weight: .bold))
                        .foregroundColor(isOn ? palette.accent : palette.glyph)
                }
                .frame(width: knob, height: knob)
                .padding(pad)
                .offset(x: isOn ? travel : 0)
            }
            .frame(width: width, height: height)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.3, dampingFraction: 0.62), value: isOn)
    }
}

// MARK: - Colour helpers

extension Color {
    /// The same colour with every channel scaled down by `amount` (0...1).
    func darker(_ amount: CGFloat) -> Color {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        guard UIColor(self).getRed(&r, green: &g, blue: &b, alpha: &a) else { return self }
        let k = max(0, 1 - amount)
        return Color(red: Double(r * k), green: Double(g * k), blue: Double(b * k), opacity: Double(a))
    }
}
