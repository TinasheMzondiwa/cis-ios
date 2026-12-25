//
//  OnboardingPrimaryButton.swift
//  ChristInSong
//
//  Created by Tinashe Mzondiwa on 2026-12-24.
//

import SwiftUI

struct OnboardingPrimaryButton: View {
    let pager: OnboardingPager
    let reduceMotion: Bool
    let action: () -> Void

    // White is hard to read on the gold Dark Mode accent.
    private static let foreground = DS.Colors.dynamic(light: 0xFFFFFF, dark: 0x1A1300)

    var body: some View {
        Button(action: action) {
            OnboardingButtonLabel(pager: pager, reduceMotion: reduceMotion)
                .font(.custom("Lato-Black", size: 16, relativeTo: .headline))
                .foregroundStyle(Self.foreground)
                .padding(.horizontal, DS.Spacing.lg)
                .frame(maxWidth: .infinity, minHeight: 56)
                .background(DS.Colors.accent, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(OnboardingPressStyle(reduceMotion: reduceMotion))
        .accessibilityLabel(pager.isLastPage ? Text("Onboarding.GetStarted") : Text("Common.Next"))
        .accessibilityIdentifier(pager.isLastPage ? "onboardingGetStarted" : "onboardingNext")
    }
}

/// Crossfades "Next" into "Get Started" in step with the pager.
private struct OnboardingButtonLabel: View {
    let pager: OnboardingPager
    let reduceMotion: Bool

    private var arrival: CGFloat {
        guard !reduceMotion else { return pager.isLastPage ? 1 : 0 }
        return min(max(pager.progress - CGFloat(pager.pageCount - 2), 0), 1)
    }

    var body: some View {
        let arrival = arrival
        let leaving = min(arrival / OnboardingMotion.labelLeavesBy, 1)
        let entering = max(0, (arrival - OnboardingMotion.labelEntersAt) / (1 - OnboardingMotion.labelEntersAt))
        let travel = reduceMotion ? 0 : OnboardingMotion.labelTravel
        let blur = reduceMotion ? 0 : OnboardingMotion.labelBlur

        ZStack {
            HStack(spacing: DS.Spacing.xs) {
                Text("Common.Next")
                    .tracking(0.2)
                    .offset(x: -travel * leaving)

                Image(systemName: "arrow.right")
                    .offset(x: 2 * travel * leaving)
            }
            .blur(radius: blur * leaving)
            .opacity(1 - leaving)

            Text("Onboarding.GetStarted")
                .tracking(0.2)
                .offset(x: travel * (1 - entering))
                .blur(radius: blur * (1 - entering))
                .opacity(entering)
        }
        .animation(reduceMotion ? OnboardingMotion.reducedFade : nil, value: pager.isLastPage)
    }
}

private struct OnboardingPressStyle: ButtonStyle {
    let reduceMotion: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: configuration.isPressed)
    }
}

private struct OnboardingPrimaryButtonPreview: View {
    @State private var pager = OnboardingPager(pageCount: 4)

    var body: some View {
        VStack(spacing: DS.Spacing.lg) {
            OnboardingPrimaryButton(pager: pager, reduceMotion: false, action: {})
            Slider(value: Bindable(pager).progress, in: 2...3)
        }
        .padding(DS.Spacing.lg)
        .background(DS.Colors.canvas)
    }
}

#Preview("Light – drag to change", traits: .sizeThatFitsLayout) {
    OnboardingPrimaryButtonPreview()
        .preferredColorScheme(.light)
}

#Preview("Dark – drag to change", traits: .sizeThatFitsLayout) {
    OnboardingPrimaryButtonPreview()
        .preferredColorScheme(.dark)
}
