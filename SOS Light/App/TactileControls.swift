//
//  TactileControls.swift
//  SOS Light
//
//  Physical-feeling controls for the SOS screen: raised caps that sink when
//  pressed, recessed pockets they sit in, and a plain on/off switch.
//  The material looks (Clay, Graphite, Moss, Harbor) get the moulded,
//  raised version in their own colours (see Theme.swift). Classic and the broadcasting screen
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
            body: theme.background, wellFill: theme.well, wellStroke: .clear,
            cap: theme.cap, capSide: theme.cap.darker(0.45),
            key: theme.key, keySide: theme.key.darker(0.5),
            main: theme.shutter, mainSide: theme.shutter.darker(0.42), mainText: theme.onShutter,
            glyph: theme.textPrimary, label: theme.textSecondary,
            accent: theme.ring, onAccent: theme.onAccent, outline: .clear, flat: false)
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
        TactileFace(label: configuration.label, pressed: configuration.isPressed,
                    shape: shape, face: face, side: side, glyph: glyph, isOn: isOn,
                    accent: accent, onAccent: onAccent, outline: outline, flat: flat,
                    depth: depth, fillsWhenOn: fillsWhenOn, haptic: haptic)
    }
}

/// The drawing behind `TactileButtonStyle`, usable by other button styles.
/// `fills`: stretch the label to the frame the caller gives (caps and keys
/// in a fixed grid); otherwise the label's own size decides.
struct TactileFace<S: InsettableShape, Label: View>: View {
    var label: Label
    var pressed: Bool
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
    var fillsWhenOn = false
    var haptic: UIImpactFeedbackGenerator.FeedbackStyle = .light
    var fills = true

    var body: some View {
        let down = pressed
        let maxSide: CGFloat? = fills ? .infinity : nil
        return Group {
            if flat {
                label
                    .foregroundColor(isOn ? onAccent : glyph)
                    .frame(maxWidth: maxSide, maxHeight: maxSide)
                    .background(shape.fill(isOn ? accent : face))
                    .overlay(shape.strokeBorder(outline, lineWidth: 1.5))
                    .contentShape(shape)
                    .scaleEffect(down ? 0.95 : 1)
                    .opacity(down ? 0.8 : 1)
            } else {
                let filled = isOn && fillsWhenOn
                label
                    .foregroundColor(filled ? onAccent : (isOn ? accent : glyph))
                    .frame(maxWidth: maxSide, maxHeight: maxSide)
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

// MARK: - Chip

/// A raised key that sizes to its label (chips, floating map buttons).
/// `main`: the look's SOS-button colour instead of the dark key colour.
/// Reserves its depth below, so callers lay it out like a plain button.
struct TactileChipStyle: ButtonStyle {
    var theme: Theme
    var main = false
    var radius: CGFloat = 14
    /// A face colour for a state that must stand out (e.g. red Stop), with
    /// white text.
    var tint: Color? = nil

    func makeBody(configuration: Configuration) -> some View {
        let palette = TactilePalette.idle(theme)
        return TactileFace(
            label: configuration.label,
            pressed: configuration.isPressed,
            shape: RoundedRectangle(cornerRadius: radius, style: .continuous),
            face: tint ?? (main ? palette.main : palette.key),
            side: tint.map { $0.darker(0.45) } ?? (main ? palette.mainSide : palette.keySide),
            glyph: tint != nil ? .white : (main ? palette.mainText : palette.glyph),
            accent: palette.accent, onAccent: palette.onAccent,
            outline: palette.flat && tint == nil ? palette.outline : .clear,
            flat: palette.flat, depth: palette.flat ? 0 : 4, fills: false)
            .padding(.bottom, palette.flat ? 0 : 4)
    }
}

/// A round raised cap for header icons (settings, copy, and so on).
struct TactileIconCap: View {
    var systemName: String
    var theme: Theme
    var size: CGFloat = 44
    var action: () -> Void

    var body: some View {
        let palette = TactilePalette.idle(theme)
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: size * 0.42, weight: .semibold))
        }
        .buttonStyle(palette.capStyle())
        .frame(width: size, height: size)
        .padding(.bottom, palette.depth)
    }
}

// MARK: - Segmented picker

/// A pocket of options; the chosen one is a raised cap with an accent ring.
/// Classic draws it flat: an outlined strip with the choice filled white.
struct TactileSegmented<Value: Hashable>: View {
    var options: [(value: Value, title: String)]
    @Binding var selection: Value
    var theme: Theme
    var height: CGFloat = 40

    var body: some View {
        let palette = TactilePalette.idle(theme)
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        return HStack(spacing: 4) {
            ForEach(options.indices, id: \.self) { index in
                let option = options[index]
                let chosen = option.value == selection
                Button {
                    if !chosen {
                        UISelectionFeedbackGenerator().selectionChanged()
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) { selection = option.value }
                    }
                } label: {
                    Text(option.title)
                        .font(.system(size: 14, weight: chosen ? .bold : .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, 6)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .foregroundColor(chosen ? (palette.flat ? palette.onAccent : palette.accent) : palette.label)
                        .background(
                            ZStack {
                                if chosen {
                                    if palette.flat {
                                        shape.fill(palette.accent)
                                    } else {
                                        shape.fill(palette.capSide).offset(y: 3)
                                        shape.fill(palette.cap)
                                            .overlay(shape.strokeBorder(palette.accent, lineWidth: 1.5))
                                    }
                                }
                            }
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(chosen ? .isSelected : [])
            }
        }
        .padding(4)
        .padding(.bottom, palette.flat ? 0 : 3)
        .frame(height: height + (palette.flat ? 8 : 11))
        .tactileWell(palette, radius: 15)
    }
}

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

/// A SwiftUI Toggle drawn as the tactile switch, so settings rows match the
/// SOS tab's torch switch. The whole row reads as one switch to VoiceOver.
struct TactileToggleStyle: ToggleStyle {
    var theme: Theme
    var symbol = ""

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 12) {
            configuration.label
            Spacer(minLength: 8)
            TactileSwitch(isOn: configuration.isOn, symbol: symbol, palette: .idle(theme),
                          width: 62, height: 36) {
                configuration.isOn.toggle()
            }
            .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityValue(configuration.isOn ? String(localized: "On") : String(localized: "Off"))
        .accessibilityAction { configuration.isOn.toggle() }
    }
}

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
                    if !symbol.isEmpty {
                        Image(systemName: symbol)
                            .font(.system(size: knob * 0.42, weight: .bold))
                            .foregroundColor(isOn ? palette.accent : palette.glyph)
                    }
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

// MARK: - Stepper

/// A number in a pocket between round − and + caps, for form rows.
/// VoiceOver reads the row as one adjustable control.
struct TactileStepper: View {
    var title: String
    @Binding var value: Int
    var range: ClosedRange<Int>
    var theme: Theme

    var body: some View {
        let palette = TactilePalette.idle(theme)
        HStack(spacing: 12) {
            Text(title)
            Spacer(minLength: 8)
            HStack(spacing: 6) {
                cap("minus", enabled: value > range.lowerBound, palette: palette) { value -= 1 }
                Text("\(value)")
                    .font(.system(size: 17, weight: .bold).monospacedDigit())
                    .foregroundColor(palette.glyph)
                    .frame(minWidth: 30)
                cap("plus", enabled: value < range.upperBound, palette: palette) { value += 1 }
            }
            .padding(4)
            .padding(.bottom, palette.flat ? 0 : 2)
            .tactileWell(palette, radius: 22)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue("\(value)")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: if value < range.upperBound { value += 1 }
            case .decrement: if value > range.lowerBound { value -= 1 }
            @unknown default: break
            }
        }
    }

    private func cap(_ symbol: String, enabled: Bool, palette: TactilePalette,
                     action: @escaping () -> Void) -> some View {
        Button {
            UISelectionFeedbackGenerator().selectionChanged()
            action()
        } label: {
            Image(systemName: symbol).font(.system(size: 14, weight: .bold))
        }
        .buttonStyle(palette.capStyle())
        .frame(width: 34, height: 34)
        .padding(.bottom, palette.flat ? 0 : 3)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.35)
    }
}

// MARK: - Date and time

/// A date and a time shown on two raised keys. Each opens a sheet in the
/// look's colours: a calendar for the day, a wheel for the time.
struct TactileDateField: View {
    var title: String
    @Binding var date: Date
    var minimum: Date? = nil
    var theme: Theme

    @State private var editing: DatePickerComponents?

    var body: some View {
        HStack(spacing: 8) {
            Text(title)
            Spacer(minLength: 8)
            key(Text(date, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated)),
                hint: String(localized: "Choose the day")) { editing = .date }
            key(Text(date, format: .dateTime.hour().minute()),
                hint: String(localized: "Choose the time")) { editing = .hourAndMinute }
        }
        .sheet(isPresented: Binding(get: { editing != nil }, set: { if !$0 { editing = nil } })) {
            TactileDateSheet(title: title, date: $date, minimum: minimum,
                             components: editing ?? .date, theme: theme)
        }
    }

    private func key(_ label: Text, hint: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            label
                .font(.system(size: 15, weight: .semibold).monospacedDigit())
                .lineLimit(1)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
        }
        .buttonStyle(TactileChipStyle(theme: theme, radius: 12))
        .accessibilityLabel(Text(title).font(.body) + Text(", ") + label)
        .accessibilityHint(hint)
    }
}

private struct TactileDateSheet: View {
    var title: String
    @Binding var date: Date
    var minimum: Date?
    var components: DatePickerComponents
    var theme: Theme
    @Environment(\.presentationMode) private var presentationMode

    var body: some View {
        VStack(spacing: 16) {
            Text(title)
                .font(.headline)
                .foregroundColor(theme.textPrimary)
                .padding(.top, 24)
            picker
                .labelsHidden()
                .accentColor(theme.isModern ? theme.accent : nil)
                .padding(.horizontal)
            Button("Done") { presentationMode.wrappedValue.dismiss() }
                .buttonStyle(ThemedPrimaryButtonStyle(theme: theme))
                .padding(.horizontal)
            Spacer(minLength: 0)
        }
        .background(theme.backgroundView.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .modifier(DateSheetHeight(components: components))
    }

    @ViewBuilder private var picker: some View {
        if let minimum = minimum {
            if components == .date {
                DatePicker("", selection: $date, in: minimum..., displayedComponents: .date)
                    .datePickerStyle(.graphical)
            } else {
                DatePicker("", selection: $date, in: minimum..., displayedComponents: .hourAndMinute)
                    .datePickerStyle(.wheel)
            }
        } else if components == .date {
            DatePicker("", selection: $date, displayedComponents: .date)
                .datePickerStyle(.graphical)
        } else {
            DatePicker("", selection: $date, displayedComponents: .hourAndMinute)
                .datePickerStyle(.wheel)
        }
    }
}

/// A half-height sheet where the system allows it (iOS 16+).
private struct DateSheetHeight: ViewModifier {
    var components: DatePickerComponents
    func body(content: Content) -> some View {
        if #available(iOS 16.0, *) {
            content.presentationDetents([.height(components == .date ? 500 : 340)])
        } else {
            content
        }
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

// MARK: - Beacon (SOS tab)
//
// The SOS tab draws a small rescue beacon inside the screen: a body in the
// look's colour with a dark rubber bumper and a screw in each corner, a
// round lamp that is the SOS button, and dark trays of keys, like the radio
// on Just Tell Me's Speaker tab. Only while idle: when SOS broadcasts, the
// body fades away and the screen itself is the signal again.
// Everything is static drawing apart from the standby light, which redraws
// every 1.5 s, so the beacon costs no battery while it sits on screen.

/// The beacon's body behind the SOS tab's controls.
struct BeaconBody: View {
    var theme: Theme
    var radius: CGFloat = 34
    /// Only the four corner screws, to lay over pages drawn on the face.
    var screwsOnly = false

    @ViewBuilder
    var body: some View {
        if screwsOnly {
            screws
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        } else {
            fullBody
        }
    }

    private var fullBody: some View {
        let outer = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let inner = RoundedRectangle(cornerRadius: radius - 7, style: .continuous)
        return ZStack {
            if theme.isModern {
                // Rubber bumper, with thicker guards over the four corners.
                outer
                    .fill(BeaconColors.bumper)
                    .overlay(outer.strokeBorder(Color.white.opacity(0.12), lineWidth: 1))
                    .overlay(cornerGuards)
                    .shadow(color: Color.black.opacity(0.45), radius: 14, x: 0, y: 8)
                inner
                    .fill(theme.background)
                    .overlay(inner.fill(LinearGradient(colors: [Color.white.opacity(0.10), .clear, Color.black.opacity(0.16)],
                                                       startPoint: .top, endPoint: .bottom)))
                    .overlay(inner.strokeBorder(LinearGradient(colors: [Color.white.opacity(0.28), Color.black.opacity(0.35)],
                                                               startPoint: .top, endPoint: .bottom), lineWidth: 1.5))
                    .padding(7)
            } else {
                // Classic: the same outline, drawn flat in black and white.
                outer
                    .fill(Color.black)
                    .overlay(outer.strokeBorder(Color.white.opacity(0.45), lineWidth: 2))
                inner
                    .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
                    .padding(7)
            }
            screws
        }
        .accessibilityHidden(true)
    }

    private var cornerGuards: some View {
        let guardShape = RoundedRectangle(cornerRadius: radius * 0.55, style: .continuous)
        let size = radius * 1.25
        return ZStack {
            ForEach(0..<4) { corner in
                guardShape
                    .fill(BeaconColors.bumper)
                    .overlay(guardShape.strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
                    .frame(width: size, height: size)
                    .padding(-2.5)
                    .frame(maxWidth: .infinity, maxHeight: .infinity,
                           alignment: Self.corners[corner])
            }
        }
    }

    private var screws: some View {
        ZStack {
            ForEach(0..<4) { corner in
                BeaconScrew(flat: !theme.isModern, angle: Double(corner) * 50 + 20)
                    .padding(15)
                    .frame(maxWidth: .infinity, maxHeight: .infinity,
                           alignment: Self.corners[corner])
            }
        }
    }

    private static let corners: [Alignment] = [.topLeading, .topTrailing, .bottomLeading, .bottomTrailing]
}

enum BeaconColors {
    static let bumper = Color(white: 0.11)
    static let tray = Color(white: 0.09)
    /// The display's lit text, like an amber LCD.
    static let amber = Color(red: 1.0, green: 0.71, blue: 0.30)
}

/// A slotted screw head holding the body together.
struct BeaconScrew: View {
    var flat: Bool
    var angle: Double
    var size: CGFloat = 10

    var body: some View {
        ZStack {
            if flat {
                Circle().strokeBorder(Color.white.opacity(0.45), lineWidth: 1)
            } else {
                Circle()
                    .fill(LinearGradient(colors: [Color(white: 0.82), Color(white: 0.45)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                    .overlay(Circle().strokeBorder(Color.black.opacity(0.45), lineWidth: 1))
            }
            Capsule()
                .fill(flat ? Color.white.opacity(0.45) : Color.black.opacity(0.55))
                .frame(width: size * 0.72, height: 1.6)
                .rotationEffect(.degrees(angle))
        }
        .frame(width: size, height: size)
    }
}

/// Letters stamped into the body: the name, and small labels like "TORCH".
struct BeaconStamp: View {
    var text: String
    var size: CGFloat
    var palette: TactilePalette

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: size, weight: .heavy, design: .monospaced))
            .tracking(size * 0.16)
            .foregroundColor(palette.label)
            .shadow(color: palette.flat ? .clear : Color.black.opacity(0.4), radius: 0, x: 0, y: 1)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
    }
}

/// The line pressed across the body between the lamp and the controls.
struct BeaconGroove: View {
    var body: some View {
        VStack(spacing: 0) {
            Rectangle().fill(Color.black.opacity(0.3)).frame(height: 1.5)
            Rectangle().fill(Color.white.opacity(0.12)).frame(height: 1)
        }
        .accessibilityHidden(true)
    }
}

/// A dark tray a row of keys sits in.
struct BeaconTray: ViewModifier {
    var palette: TactilePalette

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        return Group {
            if palette.flat {
                content
                    .padding(6)
                    .tactileWell(palette, radius: 12)
            } else {
                content
                    .padding(6)
                    .padding(.bottom, 2)
                    .background(
                        shape
                            .fill(BeaconColors.tray)
                            .overlay(shape.strokeBorder(LinearGradient(colors: [Color.black.opacity(0.6), Color.white.opacity(0.14)],
                                                                       startPoint: .top, endPoint: .bottom), lineWidth: 1.5))
                    )
            }
        }
    }
}

extension View {
    func beaconTray(_ palette: TactilePalette) -> some View {
        modifier(BeaconTray(palette: palette))
    }
}

/// A key in a beacon tray: a light, raised key that sinks and turns dark
/// when pressed. A latched key (Sound on, say) stays down, its icon lit in
/// the look's "on" colour. `tint` paints a key that must stand out (the
/// emergency number) in its own colour with white text.
struct BeaconKeyStyle: ButtonStyle {
    var palette: TactilePalette
    var latched = false
    var tint: Color? = nil
    static let depth: CGFloat = 4

    func makeBody(configuration: Configuration) -> some View {
        BeaconKey(label: configuration.label, pressed: configuration.isPressed,
                  palette: palette, latched: latched, tint: tint)
    }
}

private struct BeaconKey<Label: View>: View {
    var label: Label
    var pressed: Bool
    var palette: TactilePalette
    var latched: Bool
    var tint: Color?

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
        let depth = BeaconKeyStyle.depth
        let down = pressed || latched
        return Group {
            if palette.flat {
                label
                    .foregroundColor(latched ? palette.onAccent : palette.glyph)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    // No colour here: the flat looks (Classic, the broadcasting
                    // screen) are only black and white, so `tint` is left out.
                    .background(shape.fill(latched ? palette.accent : palette.key))
                    .overlay(shape.strokeBorder(palette.outline, lineWidth: 1.5))
                    .contentShape(shape)
                    .scaleEffect(pressed ? 0.95 : 1)
                    .opacity(pressed ? 0.8 : 1)
            } else {
                label
                    .foregroundColor(glyph(down: down))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(
                        shape
                            .fill(LinearGradient(colors: faceColors(down: down), startPoint: .top, endPoint: .bottom))
                            .overlay(shape.strokeBorder(
                                LinearGradient(colors: down ? [Color.black.opacity(0.55), Color.white.opacity(0.12)]
                                                            : [Color.white.opacity(0.7), Color.black.opacity(0.25)],
                                               startPoint: .top, endPoint: .bottom),
                                lineWidth: 1))
                    )
                    .offset(y: down ? depth * 0.75 : 0)
                    .background(
                        shape
                            .fill(tint.map { $0.darker(0.5) } ?? Color(white: 0.42))
                            .offset(y: depth)
                    )
                    .padding(.bottom, depth)
                    .contentShape(shape)
            }
        }
        .animation(.spring(response: 0.15, dampingFraction: 0.6), value: down)
        .onChange(of: pressed) { isDown in
            if isDown { UIImpactFeedbackGenerator(style: .rigid).impactOccurred() }
        }
    }

    private func faceColors(down: Bool) -> [Color] {
        if let tint {
            return down ? [tint.darker(0.35), tint.darker(0.2)] : [tint, tint.darker(0.14)]
        }
        return down ? [Color(white: 0.24), Color(white: 0.36)] : [Color(white: 0.95), Color(white: 0.76)]
    }

    private func glyph(down: Bool) -> Color {
        if tint != nil { return .white }
        if latched { return palette.accent }
        return down ? Color(white: 0.85) : Color(white: 0.14)
    }
}

/// The SOS button as the beacon's lamp: a dark bezel, a silver reflector and
/// a ringed lens in the look's SOS colour. Classic, the broadcasting screen
/// and Low Power fall back to the plain round SOS button.
struct BeaconLampStyle: ButtonStyle {
    var palette: TactilePalette
    var dimmed: Bool
    var diameter: CGFloat

    @ViewBuilder
    func makeBody(configuration: Configuration) -> some View {
        if palette.flat || dimmed {
            palette.mainStyle(dimmed: dimmed).makeBody(configuration: configuration)
        } else {
            BeaconLamp(label: configuration.label, pressed: configuration.isPressed,
                       palette: palette, diameter: diameter)
        }
    }
}

private struct BeaconLamp<Label: View>: View {
    var label: Label
    var pressed: Bool
    var palette: TactilePalette
    var diameter: CGFloat

    var body: some View {
        let d = diameter
        let lens = d * 0.76
        return ZStack {
            // Bezel
            Circle()
                .fill(LinearGradient(colors: [Color(white: 0.32), Color(white: 0.09)],
                                     startPoint: .top, endPoint: .bottom))
                .overlay(Circle().strokeBorder(LinearGradient(colors: [Color.white.opacity(0.3), Color.black.opacity(0.5)],
                                                              startPoint: .top, endPoint: .bottom), lineWidth: 1.5))
                .shadow(color: Color.black.opacity(0.45), radius: 8, x: 0, y: 5)
            // Reflector
            Circle()
                .fill(LinearGradient(colors: [Color(white: 0.93), Color(white: 0.55), Color(white: 0.82)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(Circle().strokeBorder(Color.black.opacity(0.35), lineWidth: 1))
                .frame(width: d * 0.88, height: d * 0.88)
            // Lens, with the rings of a Fresnel lens and a glint at the top
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [palette.main, palette.main, palette.main.darker(0.2)],
                                         center: .center, startRadius: 0, endRadius: lens / 2))
                ForEach([0.36, 0.58, 0.8], id: \.self) { fraction in
                    Circle()
                        .strokeBorder(palette.mainText.opacity(0.1), lineWidth: 1.5)
                        .frame(width: lens * fraction, height: lens * fraction)
                    Circle()
                        .strokeBorder(Color.white.opacity(0.3), lineWidth: 1)
                        .frame(width: lens * fraction + 3, height: lens * fraction + 3)
                }
                Ellipse()
                    .fill(Color.white.opacity(0.32))
                    .frame(width: lens * 0.34, height: lens * 0.14)
                    .rotationEffect(.degrees(-32))
                    .offset(x: -lens * 0.2, y: -lens * 0.27)
                label
                    .foregroundColor(palette.mainText)
                if pressed {
                    Circle().fill(Color.black.opacity(0.14))
                }
            }
            .frame(width: lens, height: lens)
            .overlay(Circle().strokeBorder(Color.black.opacity(0.3), lineWidth: 1))
            .scaleEffect(pressed ? 0.965 : 1)
        }
        .frame(width: d, height: d)
        .contentShape(Circle())
        .animation(.spring(response: 0.15, dampingFraction: 0.55), value: pressed)
        .onChange(of: pressed) { isDown in
            if isDown { UIImpactFeedbackGenerator(style: .heavy).impactOccurred() }
        }
    }
}

/// A small red light on the lamp's bezel: blinks on standby (redrawn every
/// 1.5 s, nothing animates in between), steady and dim in Low Power.
struct BeaconLED: View {
    var blinking: Bool
    var size: CGFloat = 9
    private static let red = Color(red: 1.0, green: 0.23, blue: 0.16)

    var body: some View {
        Group {
            if blinking {
                TimelineView(.periodic(from: .now, by: 1.5)) { context in
                    let lit = Int(context.date.timeIntervalSinceReferenceDate / 1.5) % 2 == 0
                    light(lit ? 1 : 0.2)
                }
            } else {
                light(0.35)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private func light(_ level: Double) -> some View {
        Circle()
            .fill(Self.red.opacity(0.3 + 0.7 * level))
            .overlay(Circle().strokeBorder(Color.black.opacity(0.6), lineWidth: 1))
            .shadow(color: Self.red.opacity(0.8 * level), radius: 4 * level)
    }
}

/// The torch switch beside the lamp, built like the tray keys: a light,
/// raised key that slides up in a dark slot to turn the torch on. While on,
/// the slot below it glows in the look's "on" colour.
struct BeaconToggle: View {
    var isOn: Bool
    var symbol: String
    var palette: TactilePalette
    var width: CGFloat
    var height: CGFloat
    var action: () -> Void

    var body: some View {
        let pad: CGFloat = 5
        let depth = BeaconKeyStyle.depth
        let slot = RoundedRectangle(cornerRadius: 12, style: .continuous)
        let keyShape = RoundedRectangle(cornerRadius: 8, style: .continuous)
        let keyHeight = (height - pad * 2 - depth) * 0.56
        let travel = height - pad * 2 - depth - keyHeight
        Button {
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
            action()
        } label: {
            ZStack(alignment: .bottom) {
                // The slot.
                if palette.flat {
                    slot.fill(Color.clear)
                        .overlay(slot.strokeBorder(palette.outline, lineWidth: 1.5))
                } else {
                    slot.fill(BeaconColors.tray)
                        .overlay(slot.strokeBorder(LinearGradient(colors: [Color.black.opacity(0.6), Color.white.opacity(0.14)],
                                                                  startPoint: .top, endPoint: .bottom), lineWidth: 1.5))
                }
                // The lens above the key: faintly lit while off, so the
                // switch invites a push; it glows and widens once the key
                // slides up.
                if palette.flat {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(palette.accent)
                        .frame(height: max(0, travel - 4))
                        .padding(.horizontal, pad + 4)
                        .padding(.bottom, pad + 2)
                        .opacity(isOn ? 1 : 0)
                } else {
                    let lens = RoundedRectangle(cornerRadius: 7, style: .continuous)
                    lens
                        .fill(LinearGradient(colors: [palette.accent, palette.accent.opacity(0.75)],
                                             startPoint: .top, endPoint: .bottom))
                        .overlay(lens.strokeBorder(Color.white.opacity(isOn ? 0.5 : 0.18), lineWidth: 1))
                        .shadow(color: palette.accent.opacity(isOn ? 0.8 : 0), radius: 8)
                        .opacity(isOn ? 1 : 0.45)
                        .frame(height: max(0, (isOn ? travel : travel - keyHeight * 0.1) - 4))
                        .padding(.horizontal, pad + 3)
                        .padding(.bottom, isOn ? pad + 2 : pad + keyHeight + depth + 5)
                }
                // The key.
                key(shape: keyShape, depth: depth, keyHeight: keyHeight)
                    .padding(.horizontal, pad)
                    .padding(.bottom, pad)
                    .offset(y: isOn ? -travel : 0)
            }
            .frame(width: width, height: height)
            // A brushed-metal bezel, like the SOS lamp's ring, so the switch
            // reads as its own piece of hardware on the body.
            .background(bezel)
            .contentShape(slot)
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.3, dampingFraction: 0.66), value: isOn)
    }

    @ViewBuilder
    private func key(shape: RoundedRectangle, depth: CGFloat, keyHeight: CGFloat) -> some View {
        let face = VStack(spacing: keyHeight * 0.1) {
            grip
            Image(systemName: symbol)
                .font(.system(size: keyHeight * 0.36, weight: .bold))
            grip
        }
        if palette.flat {
            face
                .foregroundColor(isOn ? palette.onAccent : palette.glyph)
                .frame(maxWidth: .infinity)
                .frame(height: keyHeight + depth)
                .background(shape.fill(isOn ? palette.accent : palette.key))
                .overlay(shape.strokeBorder(palette.outline, lineWidth: 1.5))
        } else {
            face
                .foregroundColor(Color(white: 0.14))
                .frame(maxWidth: .infinity)
                .frame(height: keyHeight)
                .background(
                    shape
                        .fill(LinearGradient(colors: [Color(white: 0.95), Color(white: 0.76)],
                                             startPoint: .top, endPoint: .bottom))
                        .overlay(shape.strokeBorder(LinearGradient(colors: [Color.white.opacity(0.7), Color.black.opacity(0.25)],
                                                                   startPoint: .top, endPoint: .bottom), lineWidth: 1))
                )
                .background(shape.fill(Color(white: 0.42)).offset(y: depth))
                .padding(.bottom, depth)
        }
    }

    @ViewBuilder
    private var bezel: some View {
        if !palette.flat {
            let ring = RoundedRectangle(cornerRadius: 15, style: .continuous)
            ring
                .fill(LinearGradient(colors: [Color(white: 0.9), Color(white: 0.62), Color(white: 0.45)],
                                     startPoint: .top, endPoint: .bottom))
                .overlay(ring.strokeBorder(Color.black.opacity(0.35), lineWidth: 1))
                .padding(-3.5)
                .shadow(color: .black.opacity(0.35), radius: 4, y: 3)
        }
    }

    /// Ridges for a thumb, above and below the icon.
    private var grip: some View {
        VStack(spacing: 2.5) {
            ForEach(0..<2) { _ in
                Capsule()
                    .fill(palette.flat ? (isOn ? palette.onAccent : palette.glyph).opacity(0.5)
                                       : Color.black.opacity(0.22))
                    .frame(width: width * 0.36, height: 2)
            }
        }
    }
}

/// The siren's speaker slots, beside the lamp. Lit in the "on" colour while
/// the loud tone is on.
struct BeaconGrille: View {
    var lit: Bool
    var palette: TactilePalette
    var width: CGFloat

    var body: some View {
        VStack(spacing: 5) {
            ForEach(0..<4) { _ in
                Capsule()
                    .fill(palette.flat ? Color.clear
                                       : (lit ? palette.accent.opacity(0.85) : Color.black.opacity(0.42)))
                    .overlay(Capsule().strokeBorder(palette.flat ? palette.outline
                                                                 : Color.white.opacity(lit ? 0 : 0.1),
                                                    lineWidth: 1))
                    .frame(width: width, height: 6)
            }
        }
        .accessibilityHidden(true)
    }
}

enum BeaconLayout {
    /// Where the standby light sits on the lamp's bezel, from the lamp's
    /// top-right corner: on the bezel's middle line, 45° up.
    static func ledInset(diameter: CGFloat) -> CGFloat { diameter * 0.168 }
}

// MARK: - Beacon parts shared by other tabs (Relax)

extension BeaconColors {
    /// Text on a beacon display: amber on dark glass, white in flat looks.
    static func ink(_ palette: TactilePalette) -> Color { palette.flat ? .white : amber }
}

extension View {
    /// Text lit on a beacon display, with a faint LCD glow.
    func beaconInk(_ palette: TactilePalette, dim: Bool = false) -> some View {
        foregroundColor(BeaconColors.ink(palette).opacity(dim ? 0.6 : 1))
            .shadow(color: palette.flat ? .clear : BeaconColors.amber.opacity(dim ? 0.2 : 0.45), radius: 2)
    }
}

/// The beacon's dark-glass display, set into the body, for any text.
struct BeaconScreen<Content: View>: View {
    var palette: TactilePalette
    var minHeight: CGFloat = 0
    @ViewBuilder var content: Content

    var body: some View {
        let glass = RoundedRectangle(cornerRadius: 12, style: .continuous)
        content
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .topLeading)
            .background(glass.fill(LinearGradient(colors: palette.flat ? [.black, .black]
                                                                       : [Color(white: 0.11), Color(white: 0.03)],
                                                  startPoint: .top, endPoint: .bottom)))
            .overlay(glass.strokeBorder(LinearGradient(colors: [Color.black.opacity(0.6), Color.white.opacity(0.18)],
                                                       startPoint: .top, endPoint: .bottom), lineWidth: 1))
            .overlay(glass.strokeBorder(Color.white.opacity(0.06), lineWidth: 1))
            .padding(5)
            .tactileWell(palette, radius: 16)
    }
}

/// The small header line on a beacon display: a status dot and a label.
struct BeaconScreenHeader: View {
    var title: String
    var trailing: String? = nil
    var lit = true
    /// A thin line under the header, before text below it.
    var rule = true
    var palette: TactilePalette

    var body: some View {
        VStack(spacing: 7) {
            HStack(spacing: 8) {
                Circle()
                    .fill(BeaconColors.ink(palette).opacity(lit ? 1 : 0.3))
                    .frame(width: 7, height: 7)
                Text(title.uppercased())
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .tracking(1)
                    .beaconInk(palette)
                    .lineLimit(1)
                Spacer(minLength: 4)
                if let trailing {
                    Text(trailing.uppercased())
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .beaconInk(palette, dim: true)
                        .lineLimit(1)
                }
            }
            if rule {
                Rectangle()
                    .fill(BeaconColors.ink(palette).opacity(0.14))
                    .frame(height: 1)
            }
        }
    }
}

/// A key for a beacon tray, with an icon, a word, or both (stacked for a
/// row of modes). A latched key stays down with its icon lit.
struct BeaconTrayKey: View {
    var systemImage: String? = nil
    var title: String? = nil
    var palette: TactilePalette
    var height: CGFloat = 46
    var latched = false
    var stacked = false
    var enabled = true
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Group {
                if stacked {
                    VStack(spacing: 3) {
                        if let systemImage { Image(systemName: systemImage).font(.system(size: 18, weight: .bold)) }
                        if let title {
                            Text(title).font(.system(size: 12, weight: .bold, design: .rounded))
                        }
                    }
                } else {
                    HStack(spacing: 7) {
                        if let systemImage { Image(systemName: systemImage) }
                        if let title { Text(title) }
                    }
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 6)
        }
        .buttonStyle(BeaconKeyStyle(palette: palette, latched: latched))
        .frame(height: height + (palette.flat ? 0 : BeaconKeyStyle.depth))
        .frame(maxWidth: .infinity)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.45)
        .accessibilityAddTraits(latched ? .isSelected : [])
    }
}

/// The breathing guide drawn as a beacon lamp: a dark bezel and silver ring
/// around dark glass, with an amber glow inside that swells as you breathe
/// in and settles as you breathe out. `level` runs from about 0.55 to 1.
struct BeaconBreathDial<Content: View>: View {
    var palette: TactilePalette
    var diameter: CGFloat
    var level: CGFloat
    var running: Bool
    @ViewBuilder var content: Content

    var body: some View {
        let d = diameter
        let ink = BeaconColors.ink(palette)
        ZStack {
            if palette.flat {
                Circle().strokeBorder(palette.outline, lineWidth: 2)
                Circle().strokeBorder(palette.outline.opacity(0.4), lineWidth: 1).padding(d * 0.08)
            } else {
                // Bezel.
                Circle()
                    .fill(LinearGradient(colors: [Color(white: 0.24), Color(white: 0.06)],
                                         startPoint: .top, endPoint: .bottom))
                    .shadow(color: Color.black.opacity(0.45), radius: 8, x: 0, y: 5)
                // Silver ring.
                Circle()
                    .strokeBorder(LinearGradient(colors: [Color(white: 0.9), Color(white: 0.5), Color(white: 0.78)],
                                                 startPoint: .top, endPoint: .bottom), lineWidth: d * 0.035)
                    .padding(d * 0.055)
                // Glass.
                Circle()
                    .fill(RadialGradient(colors: [Color(white: 0.12), Color(white: 0.03)],
                                         center: .center, startRadius: 0, endRadius: d * 0.42))
                    .padding(d * 0.09)
            }
            // Faint rings in the glass, like the lamp's lens.
            ForEach(1..<4) { ring in
                Circle()
                    .strokeBorder(ink.opacity(0.07), lineWidth: 1)
                    .frame(width: d * (0.25 + 0.17 * CGFloat(ring)), height: d * (0.25 + 0.17 * CGFloat(ring)))
            }
            // The glow that breathes.
            Circle()
                .fill(RadialGradient(colors: [ink.opacity(running ? 0.5 : 0.3), ink.opacity(0.04)],
                                     center: .center, startRadius: 0, endRadius: d * 0.4))
                .frame(width: d * 0.8, height: d * 0.8)
                .scaleEffect(0.3 + 0.7 * level)
                .shadow(color: palette.flat ? .clear : BeaconColors.amber.opacity(running ? 0.35 : 0), radius: 12)
            content
                .padding(d * 0.16)
        }
        .frame(width: d, height: d)
    }
}

// MARK: - The cat

/// SOS Light's mascot: the tuxedo cat from the app icon, in its SOS collar.
/// It appears only on calm screens (Relax, an empty Log, Support), never on
/// the SOS tab or a screen used in an emergency, and not in Classic, which
/// stays strictly black and white. It is decoration, so VoiceOver skips it.
struct CatMascot: View {
    enum Pose: String {
        case stoic = "CatStoic"
        case deadpan = "CatDeadpan"
        /// Head and collar only, fading out below the tag.
        case deadpanHead = "CatDeadpanHead"
    }

    var pose: Pose
    var height: CGFloat
    @CurrentTheme private var theme

    var body: some View {
        if theme.isModern {
            Image(pose.rawValue)
                .resizable()
                .scaledToFit()
                .frame(height: height)
                .shadow(color: .black.opacity(0.25), radius: 6, y: 4)
                .accessibilityHidden(true)
        }
    }
}

// MARK: - Scrolling display text

/// Text on a beacon display that may be longer than the display. The
/// display keeps its size; the text scrolls inside it, by dragging the text
/// or the thumb on a tactile rail at the right edge (a slot with a raised
/// key, like the torch switch). The edges fade while there is more to read,
/// so nothing is ever silently cut off. Short text shows no rail at all.
struct BeaconScrollArea<Content: View>: View {
    var palette: TactilePalette
    var height: CGFloat
    /// When this changes (a new joke, say) the text scrolls back to the top.
    var resetKey: AnyHashable
    /// Turns true when new text appears at the end (the punchline): the
    /// display then scrolls down to show it.
    var revealEnd = false
    @ViewBuilder var content: Content

    @State private var pendingReveal = false
    @State private var contentHeight: CGFloat = 0
    @State private var offset: CGFloat = 0
    @State private var dragStart: CGFloat?

    private let railWidth: CGFloat = 16

    var body: some View {
        let overflow = max(0, contentHeight - height)
        let shown = min(offset, overflow)
        HStack(alignment: .top, spacing: 10) {
            content
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .background(GeometryReader { geo in
                    Color.clear.preference(key: ScrollContentHeightKey.self, value: geo.size.height)
                })
                .offset(y: -shown)
                .frame(height: height, alignment: .top)
                .clipped()
                .mask(fade(top: shown > 1, bottom: shown < overflow - 1))
                .contentShape(Rectangle())
                .gesture(textDrag(overflow), including: overflow > 0 ? .all : .subviews)
            if overflow > 0 {
                rail(overflow: overflow, shown: shown)
                    .transition(.opacity)
            }
        }
        .frame(height: height)
        .onPreferenceChange(ScrollContentHeightKey.self) { newHeight in
            contentHeight = newHeight
            if pendingReveal {
                pendingReveal = false
                withAnimation(.easeInOut(duration: 0.35)) { offset = max(0, newHeight - height) }
            }
        }
        .onChange(of: resetKey) { _ in
            pendingReveal = false
            withAnimation(.easeOut(duration: 0.2)) { offset = 0 }
        }
        .onChange(of: revealEnd) { reveal in
            guard reveal else { return }
            pendingReveal = true
            // If the new text didn't change the height, nothing to wait for.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { pendingReveal = false }
        }
    }

    private func fade(top: Bool, bottom: Bool) -> some View {
        LinearGradient(stops: [
            .init(color: top ? .clear : .black, location: 0),
            .init(color: .black, location: top ? 0.14 : 0),
            .init(color: .black, location: bottom ? 0.82 : 1),
            .init(color: bottom ? .clear : .black, location: 1)
        ], startPoint: .top, endPoint: .bottom)
    }

    private func textDrag(_ overflow: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 4)
            .onChanged { value in
                if dragStart == nil { dragStart = min(offset, overflow) }
                offset = clamp((dragStart ?? 0) - value.translation.height, overflow)
            }
            .onEnded { _ in end(overflow) }
    }

    @ViewBuilder
    private func rail(overflow: CGFloat, shown: CGFloat) -> some View {
        let thumb = max(30, height * height / max(contentHeight, 1))
        let travel = height - thumb
        let slot = RoundedRectangle(cornerRadius: railWidth / 2, style: .continuous)
        let key = RoundedRectangle(cornerRadius: 6, style: .continuous)
        ZStack(alignment: .top) {
            if palette.flat {
                slot.strokeBorder(palette.outline, lineWidth: 1)
            } else {
                slot.fill(BeaconColors.tray)
                    .overlay(slot.strokeBorder(LinearGradient(colors: [Color.black.opacity(0.6), Color.white.opacity(0.14)],
                                                              startPoint: .top, endPoint: .bottom), lineWidth: 1))
            }
            // The thumb: a small raised key with grip ridges.
            VStack(spacing: 2.5) {
                ForEach(0..<3) { _ in
                    Capsule()
                        .fill(palette.flat ? Color.black.opacity(0.5) : Color.black.opacity(0.28))
                        .frame(width: railWidth - 8, height: 1.5)
                }
            }
            .frame(width: railWidth - 3, height: thumb - 3)
            .background(
                key.fill(palette.flat ? AnyShapeStyle(palette.glyph)
                                      : AnyShapeStyle(LinearGradient(colors: [Color(white: 0.95), Color(white: 0.74)],
                                                                     startPoint: .top, endPoint: .bottom)))
            )
            .background(key.fill(palette.flat ? Color.clear : Color(white: 0.4)).offset(y: 2))
            .padding(.top, 1.5)
            .offset(y: travel * (overflow > 0 ? shown / overflow : 0))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        if dragStart == nil {
                            dragStart = shown
                            UISelectionFeedbackGenerator().selectionChanged()
                        }
                        let perPoint = travel > 0 ? overflow / travel : 0
                        offset = clamp((dragStart ?? 0) + value.translation.height * perPoint, overflow)
                    }
                    .onEnded { _ in end(overflow) }
            )
        }
        .frame(width: railWidth, height: height)
        .accessibilityHidden(true)
    }

    private func clamp(_ value: CGFloat, _ overflow: CGFloat) -> CGFloat {
        min(max(0, value), overflow)
    }

    /// A light tap when a drag stops at the top or bottom, like a hard stop.
    private func end(_ overflow: CGFloat) {
        dragStart = nil
        if offset <= 0 || offset >= overflow {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }
}

private struct ScrollContentHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}
