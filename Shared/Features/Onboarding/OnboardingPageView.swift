//
//  OnboardingPageView.swift
//  ChristInSong
//
//  Created by Tinashe Mzondiwa on 2026-12-24.
//

import SwiftUI

struct OnboardingPageView: View {
    let page: OnboardingPage
    var sideInsets = EdgeInsets()
    let isRevealed: Bool
    let reduceMotion: Bool

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    /// iPhone in landscape.
    private var isSideBySide: Bool { verticalSizeClass == .compact }

    private var layout: AnyLayout {
        isSideBySide
            ? AnyLayout(HStackLayout(spacing: DS.Spacing.xl))
            : AnyLayout(VStackLayout(spacing: DS.Spacing.xl))
    }

    private func artworkHeight(in height: CGFloat) -> CGFloat {
        if isSideBySide { return max(120, height - DS.Spacing.md) }
        return max(150, min(height * (dynamicTypeSize.isAccessibilitySize ? 0.3 : 0.46), 380))
    }

    /// Independent of the copy, so the artwork stays level between pages.
    private func topInset(in height: CGFloat) -> CGFloat {
        dynamicTypeSize.isAccessibilitySize || isSideBySide ? DS.Spacing.xs : max(DS.Spacing.xs, (height - 480) * 0.4)
    }

    var body: some View {
        GeometryReader { geometry in
            ScrollView(.vertical) {
                layout {
                    OnboardingArtwork(
                        artwork: page.artwork,
                        artworkDescription: page.artworkDescription,
                        height: artworkHeight(in: geometry.size.height),
                        reduceMotion: reduceMotion
                    )
                    .onboardingOpening(.artwork, isRevealed: isRevealed, reduceMotion: reduceMotion)

                    VStack(spacing: DS.Spacing.sm) {
                        Text(page.title)
                            .font(.custom("EBGaramond-SemiBold", size: 30, relativeTo: .largeTitle))
                            .tracking(-0.2)
                            .foregroundStyle(DS.Colors.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity)
                            .accessibilityAddTraits(.isHeader)
                            .onboardingTextTravel(OnboardingMotion.titleTravel, reduceMotion: reduceMotion)
                            .onboardingOpening(.title, isRevealed: isRevealed, reduceMotion: reduceMotion)

                        Text(page.description)
                            .font(.custom("EBGaramond-Regular", size: 21, relativeTo: .body))
                            .lineSpacing(5)
                            .foregroundStyle(DS.Colors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity)
                            .onboardingTextTravel(OnboardingMotion.descriptionTravel, reduceMotion: reduceMotion)
                            .onboardingOpening(.description, isRevealed: isRevealed, reduceMotion: reduceMotion)
                    }
                    .multilineTextAlignment(.center)
                }
                .padding(.horizontal, DS.Spacing.lg)
                .padding(.top, topInset(in: geometry.size.height))
                .padding(.bottom, DS.Spacing.xs)
                .frame(maxWidth: isSideBySide ? 700 : 560)
                .frame(maxWidth: .infinity)
                .padding(sideInsets)
            }
            .scrollIndicators(.hidden)
            .scrollEdgeEffectHidden(true)
            .scrollBounceBehavior(.basedOnSize)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("onboardingPage\(page.id + 1)")
    }
}

#Preview("Light") {
    OnboardingPageView(page: OnboardingPage.all[0], isRevealed: true, reduceMotion: false)
        .background(DS.Colors.canvas)
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    OnboardingPageView(page: OnboardingPage.all[3], isRevealed: true, reduceMotion: false)
        .background(DS.Colors.canvas)
        .preferredColorScheme(.dark)
}
