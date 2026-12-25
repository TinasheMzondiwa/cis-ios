//
//  OnboardingMotion.swift
//  ChristInSong
//
//  Created by Tinashe Mzondiwa on 2026-12-24.
//

import SwiftUI

/// Timings and distances for the onboarding animations.
enum OnboardingMotion {
    // MARK: Opening

    enum Step: Int {
        case header, artwork, title, description, footer
    }

    static let openingDelay = 0.1
    static let openingStagger = 0.09
    static let openingSpring = Animation.spring(duration: 0.65, bounce: 0.12)
    static let openingRise: CGFloat = 22
    static let artworkOpeningScale: CGFloat = 0.94

    static func opening(_ step: Step, reduceMotion: Bool) -> Animation {
        guard !reduceMotion else { return .easeOut(duration: 0.3) }
        return openingSpring.delay(openingDelay + Double(step.rawValue) * openingStagger)
    }

    // MARK: Paging

    static let pageSpring = Animation.spring(duration: 0.55, bounce: 0)
    static let reducedFade = Animation.easeInOut(duration: 0.16)

    // Fractions of the page width, relative to the page itself.
    static let artworkTravel: CGFloat = -0.10
    static let titleTravel: CGFloat = 0.14
    static let descriptionTravel: CGFloat = 0.30

    static let artworkPagingScale: CGFloat = 0.06
    static let textFade: CGFloat = 1.3

    static let pictureOverscan: CGFloat = 1.08
    static let pictureDrift: CGFloat = 0.038

    // MARK: Controls

    static let skipToggle = Animation.smooth(duration: 0.35)

    // Fractions of the last page's arrival. They overlap so the button never looks empty.
    static let labelLeavesBy: CGFloat = 0.6
    static let labelEntersAt: CGFloat = 0.35
    static let labelTravel: CGFloat = 14
    static let labelBlur: CGFloat = 5
}

extension GeometryProxy {
    /// Pages between the enclosing page and the centre of the pager, from -1 to 1.
    var onboardingPageOffset: CGFloat {
        guard let pager = bounds(of: .scrollView(axis: .horizontal)), pager.width > 0,
              let page = bounds(of: .scrollView(axis: .vertical)) else { return 0 }
        return min(max((page.midX - pager.midX) / pager.width, -1), 1)
    }
}

private struct OnboardingOpeningModifier: ViewModifier {
    let step: OnboardingMotion.Step
    let isRevealed: Bool
    let reduceMotion: Bool

    func body(content: Content) -> some View {
        let isDisplaced = !isRevealed && !reduceMotion

        content
            .scaleEffect(isDisplaced && step == .artwork ? OnboardingMotion.artworkOpeningScale : 1)
            .offset(y: isDisplaced && step != .header ? OnboardingMotion.openingRise : 0)
            .opacity(isRevealed ? 1 : 0)
            .animation(OnboardingMotion.opening(step, reduceMotion: reduceMotion), value: isRevealed)
    }
}

extension View {
    func onboardingOpening(_ step: OnboardingMotion.Step, isRevealed: Bool, reduceMotion: Bool) -> some View {
        modifier(OnboardingOpeningModifier(step: step, isRevealed: isRevealed, reduceMotion: reduceMotion))
    }

    func onboardingTextTravel(_ travel: CGFloat, reduceMotion: Bool) -> some View {
        visualEffect { content, proxy in
            let offset = reduceMotion ? 0 : proxy.onboardingPageOffset
            return content
                .offset(x: offset * travel * proxy.size.width)
                .opacity(1 - min(abs(offset) * OnboardingMotion.textFade, 1))
        }
    }
}
