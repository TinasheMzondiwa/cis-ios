//
//  OnboardingUIView.swift
//  ChristInSong
//
//  Created by Tinashe Mzondiwa on 2026-12-24.
//

import SwiftUI

struct OnboardingUIView: View {
    private let pages = OnboardingPage.all
    private let reduceMotionOverride: Bool?
    private let onComplete: () -> Void

    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var pager = OnboardingPager(pageCount: OnboardingPage.all.count)
    @State private var scrollPosition = ScrollPosition(idType: Int.self)
    @State private var isRevealed = false
    @State private var isPageFaded = false
    @State private var showsSkip = true
    @State private var sideInsets = EdgeInsets()

    /// `reduceMotion` overrides the system setting in previews.
    init(reduceMotion: Bool? = nil, onComplete: @escaping () -> Void = {}) {
        self.reduceMotionOverride = reduceMotion
        self.onComplete = onComplete
    }

    private var reduceMotion: Bool { reduceMotionOverride ?? systemReduceMotion }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView(.horizontal) {
                    HStack(spacing: 0) {
                        ForEach(pages) { page in
                            OnboardingPageView(
                                page: page,
                                sideInsets: sideInsets,
                                isRevealed: isRevealed,
                                reduceMotion: reduceMotion
                            )
                            .containerRelativeFrame(.horizontal)
                            .accessibilityHidden(page.id != pager.selectedPage)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.paging)
                // `sideInsets` keeps page content clear of the camera housing and iPhone Duo's vertical bar.
                .ignoresSafeArea(.container, edges: .horizontal)
                .scrollIndicators(.hidden)
                .scrollEdgeEffectHidden(true)
                .clipped()
                .scrollPosition($scrollPosition)
                .onScrollGeometryChange(for: CGFloat.self) { geometry in
                    geometry.containerSize.width > 0 ? geometry.contentOffset.x / geometry.containerSize.width : 0
                } action: { _, position in
                    pager.scrolled(to: position)
                }
                .onScrollPhaseChange { _, phase in
                    pager.phaseChanged(to: phase)
                }
                .onGeometryChange(for: CGFloat.self, of: \.size.width) { _ in
                    // Realign after rotation or resizing.
                    scrollPosition.scrollTo(id: pager.selectedPage)
                }
                .opacity(isPageFaded ? 0 : 1)
                .accessibilityIdentifier("onboardingPager")

                VStack(spacing: DS.Spacing.xxs) {
                    OnboardingPageIndicator(pager: pager, reduceMotion: reduceMotion, onSelect: show)
                    OnboardingPrimaryButton(pager: pager, reduceMotion: reduceMotion, action: advance)
                }
                .frame(maxWidth: 520)
                .padding(.horizontal, DS.Spacing.lg)
                .padding(.bottom, verticalSizeClass == .compact ? DS.Spacing.xs : DS.Spacing.xl)
                .onboardingOpening(.footer, isRevealed: isRevealed, reduceMotion: reduceMotion)
            }
            .onGeometryChange(for: EdgeInsets.self, of: \.safeAreaInsets) { insets in
                sideInsets = EdgeInsets(top: 0, leading: insets.leading, bottom: 0, trailing: insets.trailing)
            }
            .background(DS.Colors.canvas.ignoresSafeArea())
            .toolbar {
                OnboardingToolbar(
                    isRevealed: isRevealed,
                    showsSkip: showsSkip,
                    reduceMotion: reduceMotion,
                    onSkip: onComplete
                )
            }
            .navigationBarTitleDisplayMode(.inline)
        }
        .onAppear { isRevealed = true }
        .onChange(of: pager.isLastPage) { _, isLastPage in
            withAnimation(reduceMotion ? OnboardingMotion.reducedFade : OnboardingMotion.skipToggle) {
                showsSkip = !isLastPage
            }
        }
        .onChange(of: pager.settledPage) {
            HapticsManager.instance.trigger(.light)
            AccessibilityNotification.ScreenChanged().post()
        }
    }

    private func advance() {
        if pager.isLastPage {
            if pager.canFinish { onComplete() }
        } else {
            show(pager.selectedPage + 1)
        }
    }

    private func show(_ page: Int) {
        guard pages.indices.contains(page) else { return }

        guard reduceMotion else {
            pager.select(page)
            withAnimation(OnboardingMotion.pageSpring) {
                scrollPosition.scrollTo(id: page)
            }
            return
        }

        withAnimation(OnboardingMotion.reducedFade) {
            isPageFaded = true
        } completion: {
            scrollPosition.scrollTo(id: page)
            pager.settle(on: page)
            withAnimation(OnboardingMotion.reducedFade) { isPageFaded = false }
        }
    }
}

#Preview("Light") {
    OnboardingUIView()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    OnboardingUIView()
        .preferredColorScheme(.dark)
}

#Preview("Reduce Motion") {
    OnboardingUIView(reduceMotion: true)
}
