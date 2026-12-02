//
//  SOS_LightApp.swift
//  SOS Light
//
//  Created by Pieter Yoshua Natanael on 11/06/24.
//

import SwiftUI

@main
struct SOS_LightApp: App {
    init() {
        MapManager.resumeRecordingIfNeeded()
        SignalReminderService.shared.activate()
        GoodMoments.appLaunched()
        // iOS 15: TextEditor has no background modifier; clear the UIKit one.
        UITextView.appearance().backgroundColor = .clear
    }

    var body: some Scene {
        WindowGroup {
            MainAppView()
        }
    }
}
