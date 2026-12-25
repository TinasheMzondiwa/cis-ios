//
//  OnboardingToolbar.swift
//  ChristInSong
//
//  Created by Tinashe Mzondiwa on 2026-12-24.
//

import SwiftUI

struct OnboardingToolbar: ToolbarContent {
    let isRevealed: Bool
    let showsSkip: Bool
    let reduceMotion: Bool
    let onSkip: () -> Void

    var body: some ToolbarContent {
        brand
        if showsSkip { skip }
    }

    private var brand: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            OnboardingBrand()
                .onboardingOpening(.header, isRevealed: isRevealed, reduceMotion: reduceMotion)
        }
        .sharedBackgroundVisibility(.hidden)
    }

    private var skip: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button(action: onSkip) {
                if #available(iOS 27.1, *) {
                    OnboardingSkipLabel()
                } else {
                    Text("Common.Skip")
                }
            }
            .tint(DS.Colors.textPrimary)
            .accessibilityIdentifier("onboardingSkip")
        }
    }
}

/// An icon in iPhone Duo's vertical bar, where longer translations don't fit, and text elsewhere.
@available(iOS 27.1, *)
private struct OnboardingSkipLabel: View {
    @Environment(\.toolbarVerticalEdge) private var verticalEdge

    var body: some View {
        if verticalEdge == nil {
            Text("Common.Skip")
        } else {
            Label("Common.Skip", systemImage: "xmark")
                .labelStyle(.iconOnly)
        }
    }
}

private struct OnboardingBrand: View {
    var body: some View {
        HStack(spacing: DS.Spacing.xs) {
            Image("logo")
                .resizable()
                .scaledToFill()
                .frame(width: 36, height: 36)
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                .accessibilityHidden(true)

            Text("Christ in Song")
                .font(.custom("Lato-Medium", size: 16, relativeTo: .headline))
                .tracking(0.1)
                .foregroundStyle(DS.Colors.textPrimary)
        }
        .fixedSize()
        .accessibilityElement(children: .combine)
    }
}

#Preview("Light") {
    NavigationStack {
        DS.Colors.canvas.ignoresSafeArea()
            .toolbar { OnboardingToolbar(isRevealed: true, showsSkip: true, reduceMotion: false, onSkip: {}) }
    }
    .preferredColorScheme(.light)
}

#Preview("Dark") {
    NavigationStack {
        DS.Colors.canvas.ignoresSafeArea()
            .toolbar { OnboardingToolbar(isRevealed: true, showsSkip: true, reduceMotion: false, onSkip: {}) }
    }
    .preferredColorScheme(.dark)
}
