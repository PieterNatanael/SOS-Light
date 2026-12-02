import SwiftUI
import StoreKit

// "Support SOS Light": the tip jar and the yearly supporter subscription.
// Honest by design: it says up front that every safety feature is free,
// and that supporting only adds thank-you extras.
struct SOSRelaxSubscriptionView: View {
    @CurrentTheme private var theme
    @Binding var isPresented: Bool

    @ObservedObject private var store = SubscriptionManager.shared

    private static let perks: [(icon: String, text: String)] = [
        ("paintpalette.fill", "Three extra colour looks: Ocean, Forest and Twilight"),
        ("app.badge.fill", "Alternative app icons"),
        ("wind", "Extra breathing patterns: 4-7-8 and Calm"),
        ("face.smiling.fill", "Unlimited jokes and riddles"),
        ("heart.fill", "A Supporter badge, and our thanks")
    ]

    var body: some View {
        ZStack {
            theme.backgroundView

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        Text(theme.label("Support SOS Light"))
                            .font(theme.titleFont(28))
                            .tracking(theme.titleTracking)
                            .foregroundColor(.white)
                        Spacer()
                        Button(action: { isPresented = false }) {
                            Image(systemName: "xmark")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(theme.textSecondary)
                                .frame(width: 36, height: 36)
                                .background(theme.elevated)
                                .clipShape(Circle())
                        }
                        .accessibilityLabel("Close")
                    }

                    promise

                    if store.isSupporter {
                        supporterBadge
                    }

                    if let thanks = store.thankYou {
                        Label(thanks, systemImage: "heart.fill")
                            .font(.subheadline.bold())
                            .foregroundColor(theme.onAccent)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(theme.accent)
                            .cornerRadius(theme.cardRadius)
                    }

                    if let error = store.errorMessage {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(error)
                                .font(.footnote)
                                .foregroundColor(theme.textSecondary)
                            Button("Try Again") { Task { await store.loadProducts() } }
                                .font(.footnote.bold())
                                .foregroundColor(theme.accent)
                        }
                    }

                    tipJar
                    yearlyCard
                    perksCard

                    Button(action: { Task { await store.restorePurchases() } }) {
                        Text("Restore Purchases")
                    }
                    .buttonStyle(ThemedSecondaryButtonStyle(theme: theme))
                    .disabled(store.isLoading)

                    links
                }
                .padding()
            }
        }
        .onAppear {
            store.thankYou = nil
            Task { await store.loadProducts() }
        }
    }

    // MARK: Sections

    private var promise: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "checkmark.shield.fill")
                .font(.system(size: 24, weight: .semibold))
                .foregroundColor(theme.accent)
            VStack(alignment: .leading, spacing: 6) {
                Text("Every safety feature is free, forever.")
                    .font(.headline)
                    .foregroundColor(.white)
                Text("SOS, sound, Send My Location, Call for help, trip plans, the medical card and the survival guide will never be behind a paywall. Supporters keep it that way, and get a few extras as thanks.")
                    .font(.subheadline)
                    .foregroundColor(theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .themedCard(theme)
    }

    private var supporterBadge: some View {
        HStack(spacing: 12) {
            Image(systemName: "heart.circle.fill")
                .font(.system(size: 30))
                .foregroundColor(theme.accent)
            VStack(alignment: .leading, spacing: 2) {
                Text("You're an SOS Light Supporter").font(.headline).foregroundColor(.white)
                Text("Thank you for keeping it free for everyone.")
                    .font(.subheadline)
                    .foregroundColor(theme.textSecondary)
            }
        }
        .themedCard(theme)
    }

    private var tipJar: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("Leave a tip")
            Text("A one-time thank-you. Any tip makes you a Supporter on this Apple ID.")
                .font(.subheadline)
                .foregroundColor(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            if store.tips.isEmpty {
                if store.isLoading {
                    ProgressView().tint(.white).frame(maxWidth: .infinity)
                } else if Self.previewTips {
                    // Development builds only: sample buttons for App Review screenshots.
                    HStack(spacing: 10) {
                        tipButton(index: 0, name: "Small tip", price: "$0.99") {}
                        tipButton(index: 1, name: "Kind tip", price: "$2.99") {}
                        tipButton(index: 2, name: "Generous tip", price: "$9.99") {}
                    }
                } else {
                    Text("Tips aren't available right now. Please try again later.")
                        .font(.footnote)
                        .foregroundColor(theme.textSecondary)
                        .themedCard(theme, padding: 12)
                }
            } else {
                HStack(spacing: 10) {
                    ForEach(Array(store.tips.enumerated()), id: \.element.id) { index, tip in
                        tipButton(index: index, name: tip.displayName, price: tip.displayPrice) {
                            Task { await store.purchase(tip) }
                        }
                    }
                }
            }
        }
    }

    // Launch with -PreviewTips (development builds only) to show sample tip
    // buttons before the products are live in App Store Connect.
    private static var previewTips: Bool {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains("-PreviewTips")
        #else
        return false
        #endif
    }

    private func tipButton(index: Int, name: String, price: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: ["cup.and.saucer.fill", "heart.fill", "star.fill"][min(index, 2)])
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(theme.accent)
                Text(name)
                    .font(.caption)
                    .foregroundColor(theme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(price)
                    .font(.headline)
                    .foregroundColor(.white)
            }
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity)
            .background(theme.surface)
            .overlay(RoundedRectangle(cornerRadius: theme.cardRadius).stroke(theme.border, lineWidth: 1))
            .cornerRadius(theme.cardRadius)
        }
        .disabled(store.isLoading)
        .accessibilityLabel("\(name), \(price)")
    }

    private var yearlyCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("Or support every year")
            if let yearly = store.yearly {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("Yearly Supporter").font(.headline).foregroundColor(.white)
                        Spacer()
                        Text("\(yearly.displayPrice) / year").font(.headline).foregroundColor(theme.accent)
                    }
                    if store.hasTipped && !store.isSubscribed {
                        // Be upfront: a tip already unlocked every extra.
                        Label("You already have all Supporter extras. The yearly option is simply ongoing support.", systemImage: "info.circle")
                            .font(.footnote)
                            .foregroundColor(theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Button(action: { Task { await store.purchase(yearly) } }) {
                        Text(store.isSubscribed ? "You're subscribed" : "Become a Yearly Supporter")
                    }
                    .buttonStyle(ThemedPrimaryButtonStyle(theme: theme))
                    .disabled(store.isSubscribed || store.isLoading)

                    Text("Auto-renews yearly unless cancelled at least 24 hours before the end of the period. Payment is charged to your Apple ID. Manage or cancel anytime in your App Store account settings.")
                        .font(.caption2)
                        .foregroundColor(theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .themedCard(theme)
            } else if store.isLoading {
                ProgressView().tint(.white).frame(maxWidth: .infinity)
            }
        }
    }

    private var perksCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("Supporter extras")
            VStack(alignment: .leading, spacing: 12) {
                ForEach(Self.perks, id: \.text) { perk in
                    HStack(spacing: 12) {
                        Image(systemName: perk.icon)
                            .foregroundColor(theme.accent)
                            .frame(width: 24)
                        Text(perk.text)
                            .font(.subheadline)
                            .foregroundColor(.white)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .themedCard(theme)
        }
    }

    private var links: some View {
        VStack(spacing: 14) {
            Button(action: { open("https://apps.apple.com/app/6504213303?action=write-review") }) {
                Label("Rate SOS Light on the App Store", systemImage: "star.bubble")
                    .font(.subheadline.bold())
                    .foregroundColor(theme.accent)
            }
            HStack(spacing: 20) {
                Button("Privacy Policy") { open("https://gogoodmood.com/apps/en/sos-light/privacy/") }
                Button("Terms of Use") { open("https://gogoodmood.com/apps/en/sos-light/terms/") }
            }
            .font(.footnote)
            .foregroundColor(theme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(theme.label(text))
            .font(theme.isModern ? .title3.bold() : .caption.bold())
            .tracking(theme.isModern ? 0 : 1)
            .foregroundColor(theme.isModern ? .white : theme.textSecondary)
    }

    private func open(_ string: String) {
        if let url = URL(string: string) { UIApplication.shared.open(url) }
    }
}
