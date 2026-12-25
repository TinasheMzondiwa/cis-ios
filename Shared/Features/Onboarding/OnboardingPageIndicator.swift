//
//  OnboardingPageIndicator.swift
//  ChristInSong
//
//  Created by Tinashe Mzondiwa on 2026-12-24.
//

import SwiftUI

/// Page dots that follow the drag.
struct OnboardingPageIndicator: View {
    let pager: OnboardingPager
    let reduceMotion: Bool
    let onSelect: (Int) -> Void

    private var label: String {
        String.localizedStringWithFormat(
            NSLocalizedString("Onboarding.PageIndicator", comment: "Current onboarding page"),
            pager.selectedPage + 1,
            pager.pageCount
        )
    }

    var body: some View {
        let progress = reduceMotion ? CGFloat(pager.selectedPage) : pager.progress

        HStack(spacing: DS.Spacing.xs) {
            ForEach(0..<pager.pageCount, id: \.self) { page in
                let activity = max(0, 1 - abs(progress - CGFloat(page)))

                Capsule()
                    .fill(DS.Colors.textTertiary.opacity(0.35 * (1 - activity)))
                    .overlay { Capsule().fill(DS.Colors.accent.opacity(activity)) }
                    .frame(width: 8 + 16 * activity, height: 8)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 44)
        .contentShape(.accessibility, Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityIdentifier("onboardingPageIndicator")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: onSelect(pager.selectedPage + 1)
            case .decrement: onSelect(pager.selectedPage - 1)
            @unknown default: break
            }
        }
    }
}

private struct OnboardingPageIndicatorPreview: View {
    @State private var pager = OnboardingPager(pageCount: 4)

    var body: some View {
        VStack(spacing: DS.Spacing.lg) {
            OnboardingPageIndicator(pager: pager, reduceMotion: false, onSelect: { _ in })
            Slider(value: Bindable(pager).progress, in: 0...3)
        }
        .padding(DS.Spacing.lg)
        .background(DS.Colors.canvas)
    }
}

#Preview("Light", traits: .sizeThatFitsLayout) {
    OnboardingPageIndicatorPreview()
        .preferredColorScheme(.light)
}

#Preview("Dark", traits: .sizeThatFitsLayout) {
    OnboardingPageIndicatorPreview()
        .preferredColorScheme(.dark)
}
