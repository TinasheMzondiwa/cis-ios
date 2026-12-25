//
//  OnboardingPager.swift
//  ChristInSong
//
//  Created by Tinashe Mzondiwa on 2026-12-24.
//

import SwiftUI

@MainActor
@Observable
final class OnboardingPager {
    let pageCount: Int

    /// Position in pages, e.g. 0.5 is halfway between the first two.
    var progress: CGFloat = 0

    /// Changes halfway through a drag, or immediately on tap.
    private(set) var selectedPage = 0

    private(set) var settledPage = 0

    @ObservationIgnored private var phase = ScrollPhase.idle

    init(pageCount: Int) {
        self.pageCount = pageCount
    }

    var isLastPage: Bool { selectedPage == pageCount - 1 }

    /// Stops quick taps on "Next" from finishing before the last page is seen.
    var canFinish: Bool { isLastPage && progress > CGFloat(pageCount) - 1.5 }

    func scrolled(to position: CGFloat) {
        progress = min(max(position, 0), CGFloat(pageCount - 1))

        // A tap has already selected its destination.
        if phase == .interacting || phase == .decelerating {
            select(Int(progress.rounded()))
        }
    }

    func phaseChanged(to newPhase: ScrollPhase) {
        phase = newPhase
        if newPhase == .idle { settle(on: Int(progress.rounded())) }
    }

    func select(_ page: Int) {
        let page = min(max(page, 0), pageCount - 1)
        if page != selectedPage { selectedPage = page }
    }

    func settle(on page: Int) {
        select(page)
        if settledPage != selectedPage { settledPage = selectedPage }
    }
}
