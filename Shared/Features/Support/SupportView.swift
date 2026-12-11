//
//  SupportView.swift
//  ChristInSong
//
//  Created by Tinashe  on 2020/07/14.
//

import SwiftUI
import StoreKit
#if canImport(FirebaseAnalytics)
import FirebaseAnalytics
#endif

struct SupportView: View {
    @EnvironmentObject var manager: StoreManager
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dsFontDesign) private var fontDesign
    @StateObject private var bannerManager = BannerManager.shared

    private var navTitle: String = NSLocalizedString("Support.Promo.Title", comment: "Title")

    var body: some View {
        #if os(iOS)
        NavigationStack {
            content
                .navigationTitle(navTitle)
                .navigationBarTitleDisplayMode(.inline)
        }
        #else
        content
            .frame(minWidth: 300, idealWidth: 500)
        #endif
    }

    var content: some View {
        ScrollView {
            VStack(spacing: DS.Spacing.xl) {
                DSCard(padding: DS.Spacing.xl) {
                    VStack(spacing: DS.Spacing.md) {
                        Image("SupportImg")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 170, height: 170)

                        DSPill(
                            text: NSLocalizedString("Support", value: "Support", comment: ""),
                            systemImage: "heart.fill",
                            style: .tinted
                        )

                        Text(LocalizedStringKey("Support.Promo.Desc"))
                            .font(DS.Typography.subheadline(fontDesign))
                            .foregroundStyle(DS.Colors.textSecondary)
                            .multilineTextAlignment(.center)
                            .lineSpacing(3)
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(.horizontal, sizeClass == .regular ? 44 : DS.Spacing.lg)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .center, spacing: DS.Spacing.md) {
                        ForEach(manager.productIDs, id: \.self) { product in
                            ProductView(id: product)
                                .productViewStyle(.regular)
                                .onInAppPurchaseCompletion { _, result in
                                    if case .success(let purchaseResult) = result,
                                       case .success(let verificationResult) = purchaseResult,
                                       case .verified(let transaction) = verificationResult {
                                        manager.lastProductID = transaction.productID
                                        manager.showThankYou = true

                                        #if canImport(FirebaseAnalytics)
                                        Analytics.logTransaction(transaction)
                                        #endif
                                        await transaction.finish()
                                    }
                                }
                                .tint(DS.Colors.accent)
                                .dsCardStyle(padding: DS.Spacing.md, radius: DS.Radius.card)
                        }
                    }
                    .padding(.horizontal, sizeClass == .regular ? 44 : DS.Spacing.lg)
                }

                VStack(spacing: DS.Spacing.sm) {
                    DSSectionFooter(text: "Support.Promo.Terms", alignment: .center)

                    HStack(spacing: DS.Spacing.md) {
                        Link(LocalizedStringKey("Support.Terms"), destination: URL(string: WebLink.appleTerms.rawValue)!)
                        Text("·")
                            .foregroundStyle(DS.Colors.textTertiary)
                        Link(LocalizedStringKey("Support.Privacy"), destination: URL(string: WebLink.policy.rawValue)!)
                    }
                    .font(DS.Typography.footnote(fontDesign, weight: .semibold))
                    .tint(DS.Colors.accent)
                }
                .padding(.horizontal, sizeClass == .regular ? 44 : DS.Spacing.lg)
                .padding(.bottom, 80)
            }
            .padding(.top, DS.Spacing.sm)
            .frame(maxWidth: .infinity)
        }
        .dsCanvasBackground()
        .sheet(isPresented: $manager.showThankYou) {
            ThankYouView(productID: manager.lastProductID)
        }
        .onChange(of: manager.showThankYou) { _, showThankYou in
            if showThankYou {
                bannerManager.dismissBanner()
            }
        }
        .task {
            AnalyticsManager.shared.logScreen(name: "SupportView")
        }
    }
}

struct SupportView_Previews: PreviewProvider {
    static var previews: some View {
        SupportView()
            .environmentObject(StoreManager.shared)
            .preferredColorScheme(.dark)
    }
}
