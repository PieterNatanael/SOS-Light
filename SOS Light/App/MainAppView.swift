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
    
    var body: some View {
        TabView(selection: $selectedTab) {
            ContentView()
                .tabItem {
                    Image(systemName: "light.max")
                    Text("SOS")
                }
                .tag(0)
            
            CompassView()
                .tabItem {
                    Image(systemName: "location.north.circle.fill")
                    Text("Compass")
                }
                .tag(1)
            
            DiaryView(dataStore: diaryStore)
                .tabItem {
                    Image(systemName: "square.and.pencil")
                    Text("Log")
                }
                .tag(2)
            
            
            DirectionView()
                .tabItem {
                    Image(systemName: "figure.walk")
                    Text("Location")
                }
                .tag(3)
            
            SOSRelaxView()
                .tabItem {
                    Image(systemName: "face.smiling")
                    Text("Relax")
                }
                .tag(4)

            
        }
        // The whole app is designed dark; never let Light Mode turn system
        // text (e.g. the compass letters) black on a black background.
        .preferredColorScheme(.dark)
        // A Siri / Shortcuts request always lands on the SOS tab.
        .onChange(of: actionRouter.pendingAction) { action in
            if action != nil { selectedTab = 0 }
        }
        // The bar under the tabs takes the look's background colour.
        .onChange(of: theme.look) { _ in TabBarStyle.apply(theme) }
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
