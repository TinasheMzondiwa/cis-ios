//
//  OnboardingArtwork.swift
//  ChristInSong
//
//  Created by Tinashe Mzondiwa on 2026-12-24.
//

import SwiftUI

/// Illustration card whose picture drifts inside its frame while paging.
struct OnboardingArtwork: View {
    let artwork: String
    let artworkDescription: LocalizedStringKey
    let height: CGFloat
    let reduceMotion: Bool

    @Environment(\.colorScheme) private var colorScheme

    private var cardShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
    }

    var body: some View {
        Color.clear
            // Avoids cropping the artwork on short screens.
            .frame(maxWidth: height * 1.4)
            .frame(height: height)
            .overlay {
                Image(artwork)
                    .resizable()
                    .scaledToFill()
                    // Dims the pale background in Dark Mode.
                    .colorMultiply(colorScheme == .dark ? Color(white: 0.86) : .white)
                    .visualEffect { [reduceMotion] content, proxy in
                        let offset = reduceMotion ? 0 : proxy.onboardingPageOffset
                        return content
                            .scaleEffect(reduceMotion ? 1 : OnboardingMotion.pictureOverscan)
                            .offset(x: -offset * OnboardingMotion.pictureDrift * proxy.size.width)
                    }
            }
            .clipShape(cardShape)
            .overlay {
                cardShape.strokeBorder(DS.Colors.cardBorder, lineWidth: 1)
            }
            .visualEffect { [reduceMotion] content, proxy in
                let offset = reduceMotion ? 0 : proxy.onboardingPageOffset
                return content
                    .scaleEffect(1 - abs(offset) * OnboardingMotion.artworkPagingScale)
                    .offset(x: offset * OnboardingMotion.artworkTravel * proxy.size.width)
            }
            .accessibilityElement()
            .accessibilityLabel(Text(artworkDescription))
            .accessibilityAddTraits(.isImage)
    }
}

#Preview("Light", traits: .sizeThatFitsLayout) {
    OnboardingArtwork(
        artwork: OnboardingPage.all[0].artwork,
        artworkDescription: OnboardingPage.all[0].artworkDescription,
        height: 280,
        reduceMotion: false
    )
    .padding(DS.Spacing.lg)
    .background(DS.Colors.canvas)
    .preferredColorScheme(.light)
}

#Preview("Dark", traits: .sizeThatFitsLayout) {
    OnboardingArtwork(
        artwork: OnboardingPage.all[1].artwork,
        artworkDescription: OnboardingPage.all[1].artworkDescription,
        height: 280,
        reduceMotion: false
    )
    .padding(DS.Spacing.lg)
    .background(DS.Colors.canvas)
    .preferredColorScheme(.dark)
}
