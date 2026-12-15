//
//  MainAppView.swift
//  SOS Light
//
//  Created by Pieter Yoshua Natanael on 30/11/24.
//

import SwiftUI
import CoreLocation
import UIKit

struct MainAppView: View {
    @State private var selectedTab = 0
    // Owned here so it's created once — building DataStore() inline in body
    // re-created it (and re-read UserDefaults) on every tab switch.
    @StateObject private var diaryStore = DataStore()
    @ObservedObject private var actionRouter = SOSActionRouter.shared
    @CurrentTheme private var theme

    init() {
        TabBarStyle.apply(CurrentTheme().wrappedValue)
    }
    
    @ObservedObject private var deck = TabDeck.shared

    var body: some View {
        let palette: TactilePalette = deck.broadcasting ? .broadcasting(onWhite: false) : .idle(theme)
        let shell = !deck.broadcasting
        // One device for the whole app: each tab is drawn on its face, and
        // the tab keys sit along its bottom edge. Apple's tab bar is hidden;
        // TabView stays underneath so each tab keeps its state and its own
        // appear/disappear (the compass stops when you leave it).
        // On a screen clearly wider than tall (iPhone Duo open, iPad on its
        // side) the device turns sideways and each tab uses two columns.
        // On an iPad the device is drawn at phone size and scaled up as one
        // piece, so every tab grows (lamp, keys, text) without its own iPad
        // layout. Phones and the iPhone Duo are drawn 1:1.
        GeometryReader { outer in
        let zoom = DeviceShape.zoom(for: outer.size)
        let canvas = CGSize(width: outer.size.width / zoom, height: outer.size.height / zoom)
        let wide = DeviceShape.isWide(canvas)
        VStack(spacing: 0) {
            TabView(selection: $selectedTab) {
                ContentView()
                    .hidesSystemTabBar()
                    .tag(0)
                CompassView()
                    .hidesSystemTabBar()
                    .tag(1)
                DiaryView(dataStore: diaryStore)
                    .hidesSystemTabBar()
                    .tag(2)
                DirectionView()
                    .hidesSystemTabBar()
                    .tag(3)
                SOSRelaxView()
                    .hidesSystemTabBar()
                    .tag(4)
            }
            .environment(\.deviceIsWide, wide)
            // Scrolling pages stay on the device's face.
            // Round only the top corners: the face runs on into the keys.
            // No mask while SOS flashes, so the light reaches the screen's
            // edges, under the status bar too.
            .modifier(FaceMask(on: shell))
            .padding(.horizontal, shell ? 8.5 : 0)
            .padding(.top, shell ? 8.5 : 0)

            // Hidden while SOS flashes with its controls tucked away, so the
            // light fills the screen.
            if !deck.hidden {
                VStack(spacing: 10) {
                    if shell {
                        BeaconGroove()
                    }
                    DeviceTabBar(selection: $selectedTab, palette: palette)
                }
                .padding(.horizontal, shell ? 20 : 12)
                .padding(.top, shell ? 2 : 8)
                .padding(.bottom, shell ? 20 : 8)
                .transition(.opacity)
            }
        }
        .background(BeaconBody(theme: theme).opacity(shell ? 1 : 0))
        .overlay(BeaconBody(theme: theme, screwsOnly: true).opacity(shell ? 1 : 0))
        // On iPad the device keeps phone-like proportions and floats in the
        // middle, with the backdrop showing all round, like a gadget.
        .frame(maxWidth: shell ? (wide ? (zoom > 1 ? 900 : 1000) : (zoom > 1 ? 460 : 440)) : .infinity,
               maxHeight: shell && zoom > 1 ? (wide ? 700 : 880) : .infinity)
        .padding(.horizontal, shell ? 10 : 0)
        .padding(.vertical, shell ? 6 : 0)
        .frame(width: canvas.width, height: canvas.height)
        .scaleEffect(zoom)
        .frame(width: outer.size.width, height: outer.size.height)
        }
        .background(barBackdrop.edgesIgnoringSafeArea(.all))
        // The keyboard slides over the keys instead of pushing them up into
        // the page; the Log tab keeps its note and Save at the top.
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .animation(.easeInOut(duration: 0.3), value: deck.hidden)
        .animation(.easeInOut(duration: 0.3), value: deck.broadcasting)
        // The whole app is designed dark; never let Light Mode turn system
        // text (e.g. the compass letters) black on a black background.
        .preferredColorScheme(.dark)
        // A Siri / Shortcuts request always lands on the SOS tab.
        .onChange(of: actionRouter.pendingAction) { action in
            if action != nil { selectedTab = 0 }
        }
        .onChange(of: theme.look) { _ in TabBarStyle.apply(theme) }
    }

    /// Behind the device: a shade darker than the look. Black while SOS
    /// flashes (the SOS tab paints the flash itself).
    private var barBackdrop: Color {
        if deck.broadcasting || !theme.isModern { return .black }
        return theme.background.darker(0.4)
    }
}

// MARK: - Sideways device

enum DeviceShape {
    /// How much to scale the device up: 1 on phones and the iPhone Duo,
    /// a little more on an iPad. Kept to 1.2 at most: iPad points are
    /// already physically larger than iPhone points, so the keys end up
    /// about 1.3-1.4x their iPhone size, a gadget rather than a kiosk.
    static func zoom(for size: CGSize) -> CGFloat {
        guard min(size.width, size.height) >= 700 else { return 1 }
        // Leave room around the device: portrait needs about 1050 pt of
        // height for a 1.0 scale, on its side about 780 pt.
        let room: CGFloat = size.height > size.width ? 1050 : 780
        return max(1, min(size.height / room, 1.2))
    }

    /// Wide enough for two columns: the open iPhone Duo, an iPad on its
    /// side. Phones (portrait only) never are.
    static func isWide(_ size: CGSize) -> Bool {
        size.width >= 700 && size.width > size.height * 1.15
    }
}

private struct DeviceIsWideKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// The device is sideways: lay the tab out in two columns.
    var deviceIsWide: Bool {
        get { self[DeviceIsWideKey.self] }
        set { self[DeviceIsWideKey.self] = newValue }
    }
}

// MARK: - Device tab keys

/// What the tab keys need to know from the SOS screen.
final class TabDeck: ObservableObject {
    static let shared = TabDeck()
    /// SOS is flashing: the keys turn plain black and white.
    @Published var broadcasting = false
    /// SOS has tucked its controls away: the keys go too.
    @Published var hidden = false
}

/// The five tabs as a row of text keys along the device's bottom edge:
/// the current tab stays pressed in, its name lit, like the Sound key.
struct DeviceTabBar: View {
    @Binding var selection: Int
    var palette: TactilePalette

    private static let titles = ["SOS", String(localized: "Compass"), String(localized: "Log"), String(localized: "Location"), String(localized: "Relax")]

    var body: some View {
        HStack(spacing: 5) {
            ForEach(Self.titles.indices, id: \.self) { index in
                let chosen = selection == index
                Button {
                    guard !chosen else { return }
                    UISelectionFeedbackGenerator().selectionChanged()
                    selection = index
                } label: {
                    Text(Self.titles[index])
                        .font(.system(size: 13, weight: .heavy, design: .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, 3)
                }
                .buttonStyle(BeaconKeyStyle(palette: palette, latched: chosen))
                .frame(height: 36 + (palette.flat ? 0 : BeaconKeyStyle.depth))
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(chosen ? .isSelected : [])
                .accessibilityHint(chosen ? "" : String(localized: "Opens the \(Self.titles[index]) tab"))
            }
        }
        .beaconTray(palette)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Tabs")
    }
}

extension View {
    /// Hides Apple's tab bar for this tab (the device's own keys replace
    /// it) and paints the device's face behind the page, since TabView
    /// draws its pages on black.
    @ViewBuilder
    func hidesSystemTabBar() -> some View {
        if #available(iOS 16.0, *) {
            self.toolbar(.hidden, for: .tabBar)
                .background(DeviceFace().edgesIgnoringSafeArea(.all))
        } else {
            self.background(DeviceFace().edgesIgnoringSafeArea(.all))
        }
    }
}

/// Keeps the same view tree on and off (an `if` here would rebuild every
/// tab and drop the SOS screen's state); off, the mask simply reaches well
/// past the screen's edges.
private struct FaceMask: ViewModifier {
    var on: Bool

    func body(content: Content) -> some View {
        content.mask(
            RoundedRectangle(cornerRadius: on ? 25.5 : 0, style: .continuous)
                .padding(.bottom, -40)
                .padding(on ? 0 : -400)
        )
    }
}

/// The face of the device in the look's colour, lit from above, matching
/// the body drawn around it. Classic is black.
private struct DeviceFace: View {
    @CurrentTheme private var theme

    var body: some View {
        if theme.isModern {
            theme.background
                .overlay(LinearGradient(colors: [Color.white.opacity(0.10), Color.white.opacity(0.02), Color.black.opacity(0.13)],
                                        startPoint: .top, endPoint: .bottom))
        } else {
            Color.black
        }
    }
}

// MARK: - Tab bar colours

/// The tab bar is UIKit, so SwiftUI colours don't reach it: this sets the
/// appearance for new bars and repaints the ones already on screen. While
/// SOS flashes it stays black, so the screen is only ever black and white.
enum TabBarStyle {
    private static var theme = Theme(look: AppLook.standard)
    private static var broadcasting = false

    static func apply(_ theme: Theme) {
        self.theme = theme
        update()
    }

    static func setBroadcasting(_ on: Bool) {
        guard on != broadcasting else { return }
        broadcasting = on
        TabDeck.shared.broadcasting = on
        update()
    }

    private static func update() {
        let appearance = UITabBarAppearance()
        // iOS 26 floats the tabs on glass; an opaque bar there stops the page
        // at the bar and leaves a black strip under it. Keep it transparent
        // so each page's background runs to the bottom of the screen.
        let floating: Bool
        if #available(iOS 26.0, *) { floating = true } else { floating = false }
        if floating {
            appearance.configureWithTransparentBackground()
        } else {
            appearance.configureWithOpaqueBackground()
            appearance.backgroundColor = broadcasting ? .black : UIColor(theme.background)
            appearance.shadowColor = .clear
        }

        let normalColor = UIColor(white: 0.65, alpha: 1.0)
        appearance.stackedLayoutAppearance.normal.iconColor = normalColor
        appearance.stackedLayoutAppearance.normal.titleTextAttributes = [.foregroundColor: normalColor]
        appearance.stackedLayoutAppearance.selected.iconColor = .white
        appearance.stackedLayoutAppearance.selected.titleTextAttributes = [.foregroundColor: UIColor.white]

        let proxy = UITabBar.appearance()
        proxy.standardAppearance = appearance
        proxy.scrollEdgeAppearance = appearance
        proxy.isTranslucent = floating

        for bar in liveTabBars() {
            // The device's own keys replace the bar (iOS 15 has no SwiftUI
            // way to hide it).
            bar.isHidden = true
            bar.standardAppearance = appearance
            bar.scrollEdgeAppearance = appearance
            bar.isTranslucent = floating
        }
    }

    private static func liveTabBars() -> [UITabBar] {
        let windows = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
        var bars: [UITabBar] = []
        func search(_ view: UIView) {
            if let bar = view as? UITabBar { bars.append(bar); return }
            view.subviews.forEach(search)
        }
        windows.forEach(search)
        return bars
    }
}
