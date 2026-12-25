//
//  OnboardingPage.swift
//  ChristInSong
//
//  Created by Tinashe Mzondiwa on 2026-12-24.
//

import SwiftUI

struct OnboardingPage: Identifiable {
    let id: Int
    let title: LocalizedStringKey
    let description: LocalizedStringKey
    let artwork: String
    let artworkDescription: LocalizedStringKey

    static let all: [OnboardingPage] = [
        OnboardingPage(
            id: 0,
            title: "Onboarding.Page1.Title",
            description: "Onboarding.Page1.Description",
            artwork: "OnboardingHymnals",
            artworkDescription: "Onboarding.Artwork.Hymnals"
        ),
        OnboardingPage(
            id: 1,
            title: "Onboarding.Page2.Title",
            description: "Onboarding.Page2.Description",
            artwork: "OnboardingSanctuary",
            artworkDescription: "Onboarding.Artwork.Sanctuary"
        ),
        OnboardingPage(
            id: 2,
            title: "Onboarding.Page3.Title",
            description: "Onboarding.Page3.Description",
            artwork: "OnboardingAnywhere",
            artworkDescription: "Onboarding.Artwork.Anywhere"
        ),
        OnboardingPage(
            id: 3,
            title: "Onboarding.Page4.Title",
            description: "Onboarding.Page4.Description",
            artwork: "OnboardingVolunteers",
            artworkDescription: "Onboarding.Artwork.Volunteers"
        )
    ]
}
