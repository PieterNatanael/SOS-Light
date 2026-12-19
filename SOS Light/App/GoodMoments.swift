//
//  GoodMoments.swift
//  SOS Light
//
//  When to ask for a rating or gently mention the tip jar.
//
//  Rules:
//  • Only right after something positive: finishing a breathing session,
//    tapping I'm Back Safe after a trip, or a calm fake call (answered, at
//    least 30 seconds, ended with End Call; see FakeCallStore.end).
//  • Never during or soon after an emergency (SOS or Send My Location used
//    in the last 6 hours, or battery below 20%).
//  • Rarely: a rating request at most every 4 months (iOS adds its own
//    limit of 3 a year).
//  • The tip jar is only mentioned inline (a small optional line), never
//    as a pop-up, and never to Supporters.
//

import UIKit
import StoreKit

enum GoodMoments {
    private static let launchesKey = "GoodMoments.launches"
    private static let lastGoodKey = "GoodMoments.lastGoodMoment"
    private static let lastReviewKey = "GoodMoments.lastReviewAsk"

    private static var defaults: UserDefaults { .standard }

    static func appLaunched() {
        defaults.set(defaults.integer(forKey: launchesKey) + 1, forKey: launchesKey)
    }

    /// Call right after a positive moment. May show Apple's rating prompt.
    /// `afterCalmFakeCall`: the fake call itself marked the last 6 hours as a possible
    /// emergency, so only the battery is checked; FakeCallStore has already made sure
    /// no real emergency came before or during the call.
    static func celebrate(afterCalmFakeCall: Bool = false) {
        defaults.set(Date(), forKey: lastGoodKey)
        let emergency = afterCalmFakeCall ? EmergencyContext.isBatteryLow : EmergencyContext.isLikelyEmergency
        guard !emergency,
              defaults.integer(forKey: launchesKey) >= 3,
              daysSince(lastReviewKey) >= 120 else { return }
        defaults.set(Date(), forKey: lastReviewKey)
        // Let the moment land (haptic, "Well done") before the prompt appears.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            guard let scene = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .first(where: { $0.activationState == .foregroundActive }) else { return }
            SKStoreReviewController.requestReview(in: scene)
        }
    }

    /// Whether a small, inline "leave a tip" line may appear at a good
    /// moment. Never for Supporters, never near an emergency.
    static var canMentionSupport: Bool {
        !EmergencyContext.isLikelyEmergency
            && !defaults.bool(forKey: SubscriptionManager.supporterDefaultsKey)
    }

    private static func daysSince(_ key: String) -> Double {
        guard let date = defaults.object(forKey: key) as? Date else { return .infinity }
        return Date().timeIntervalSince(date) / 86_400
    }
}
