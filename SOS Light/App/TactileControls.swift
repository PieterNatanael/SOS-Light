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
        .accessibilityValue(configuration.isOn ? "On" : "Off")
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
                hint: "Choose the day") { editing = .date }
            key(Text(date, format: .dateTime.hour().minute()),
                hint: "Choose the time") { editing = .hourAndMinute }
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
