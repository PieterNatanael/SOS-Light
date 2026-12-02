//
//  SubscriptionManager.swift
//  SOS Light
//
//  Created by Pieter Yoshua Natanael on 05/05/25.
//
//  How SOS Light makes money: every safety feature is free, forever.
//  People can support the app with
//    • a yearly supporter subscription (com.soslight.fullversion), or
//    • a one-off tip (three sizes, consumable in-app purchases).
//  Either makes them a "Supporter", which unlocks a few thank-you extras
//  (colour looks, app icons, breathing patterns, unlimited jokes) — never
//  anything safety-related.
//
//  Supporter status is mirrored to UserDefaults ("Supporter.isSupporter")
//  so views can read it synchronously, e.g. the theme.
//

import SwiftUI
import StoreKit

@MainActor
class SubscriptionManager: ObservableObject {
    static let shared = SubscriptionManager()

    nonisolated static let yearlyID = "com.soslight.fullversion"
    nonisolated static let tipIDs = ["com.soslight.tip.small", "com.soslight.tip.medium", "com.soslight.tip.large"]
    nonisolated static let supporterDefaultsKey = "Supporter.isSupporter"
    nonisolated private static let tippedDefaultsKey = "Supporter.hasTipped"

    @Published var yearly: Product?
    @Published var tips: [Product] = []
    @Published private(set) var isSubscribed = false
    @Published private(set) var hasTipped = UserDefaults.standard.bool(forKey: SubscriptionManager.tippedDefaultsKey)
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var thankYou: String?

    var isSupporter: Bool { isSubscribed || hasTipped }

    private var updateListenerTask: Task<Void, Never>?

    init() {
        updateListenerTask = listenForTransactions()
        Task { await refreshStatus() }
    }

    deinit {
        updateListenerTask?.cancel()
    }

    // Purchases that finish outside a direct purchase() call: renewals,
    // Ask to Buy approvals, purchases made on another device.
    private func listenForTransactions() -> Task<Void, Never> {
        Task.detached { [weak self] in
            for await result in StoreKit.Transaction.updates {
                guard case .verified(let transaction) = result else { continue }
                await self?.handle(transaction)
                await transaction.finish()
            }
        }
    }

    // MARK: Products

    func loadProducts() async {
        guard yearly == nil || tips.isEmpty else { return }
        isLoading = true
        errorMessage = nil
        do {
            let products = try await Product.products(for: [Self.yearlyID] + Self.tipIDs)
            yearly = products.first { $0.id == Self.yearlyID }
            tips = products.filter { Self.tipIDs.contains($0.id) }.sorted { $0.price < $1.price }
            if products.isEmpty {
                errorMessage = "Couldn't reach the App Store. Check your connection and try again."
            }
        } catch {
            errorMessage = "Couldn't reach the App Store. Check your connection and try again."
        }
        isLoading = false
    }

    // MARK: Buying

    func purchase(_ product: Product) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            switch try await product.purchase() {
            case .success(let verification):
                guard case .verified(let transaction) = verification else {
                    errorMessage = "The purchase couldn't be verified."
                    return
                }
                handle(transaction)
                await transaction.finish()
                thankYou = Self.tipIDs.contains(product.id)
                    ? "Thank you! Your tip keeps SOS Light free for everyone."
                    : "Thank you for supporting SOS Light!"
            case .pending:
                errorMessage = "Your purchase is waiting for approval."
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            errorMessage = "Purchase failed: \(error.localizedDescription)"
        }
    }

    func restorePurchases() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            try await AppStore.sync()
            await refreshStatus()
            if !isSupporter {
                errorMessage = "No previous support found for this Apple ID."
            }
        } catch {
            errorMessage = "Couldn't restore: \(error.localizedDescription)"
        }
    }

    // MARK: Status

    func refreshStatus() async {
        var subscribed = false
        for await result in StoreKit.Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productID == Self.yearlyID,
               transaction.revocationDate == nil {
                subscribed = true
            }
        }
        isSubscribed = subscribed

        // Tips are consumables. On iOS 18+ (with SKIncludeConsumableInAppPurchaseHistory
        // in Info.plist) they appear in the history, so a reinstall keeps the
        // perks; on older iOS the local flag is the record.
        if !hasTipped {
            for await result in StoreKit.Transaction.all {
                if case .verified(let transaction) = result,
                   Self.tipIDs.contains(transaction.productID),
                   transaction.revocationDate == nil {
                    markTipped()
                    break
                }
            }
        }
        publishSupporter()
    }

    private func handle(_ transaction: StoreKit.Transaction) {
        if Self.tipIDs.contains(transaction.productID), transaction.revocationDate == nil {
            markTipped()
        }
        if transaction.productID == Self.yearlyID {
            Task { await refreshStatus() }
        }
        publishSupporter()
    }

    private func markTipped() {
        hasTipped = true
        UserDefaults.standard.set(true, forKey: Self.tippedDefaultsKey)
    }

    private func publishSupporter() {
        UserDefaults.standard.set(isSupporter, forKey: Self.supporterDefaultsKey)
    }
}
