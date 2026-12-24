//
//  AdaptivePresentationMediaLayout.swift
//  ChristInSong
//

import SwiftUI

struct PresentationMediaPanes: Equatable {
    let video: CGRect?
    let pager: CGRect

    var isSideBySide: Bool {
        guard let video else { return false }
        return video.maxX <= pager.minX + 0.5
    }
}

/// Adaptive container that positions an optional 16:9 video pane alongside or above
/// the horizontal stanza pager while preserving view identity across rotation and
/// iPhone Duo fold/unfold transitions.
struct AdaptivePresentationMediaLayout<VideoContent: View, PagerContent: View>: View {
    let videoId: String?
    var paneSpacing: CGFloat = 12
    @ViewBuilder let videoContent: (String) -> VideoContent
    @ViewBuilder let pagerContent: (CGSize) -> PagerContent

    private var validVideoId: String? {
        guard let trimmed = videoId?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }

    var body: some View {
        GeometryReader { proxy in
            let containerSize = proxy.size
            let panes = Self.calculateMediaPanes(
                containerSize: containerSize,
                hasVideo: validVideoId != nil,
                spacing: paneSpacing
            )

            ZStack(alignment: .topLeading) {
                if let activeId = validVideoId, let videoBounds = panes.video {
                    videoPane(
                        videoId: activeId,
                        bounds: videoBounds,
                        alignTop: !panes.isSideBySide
                    )
                    .frame(width: videoBounds.width, height: videoBounds.height)
                    .offset(x: videoBounds.minX, y: videoBounds.minY)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }

                pagerContent(panes.pager.size)
                    .frame(width: panes.pager.width, height: panes.pager.height)
                    .offset(x: panes.pager.minX, y: panes.pager.minY)
            }
            .frame(width: containerSize.width, height: containerSize.height, alignment: .topLeading)
        }
    }

    @ViewBuilder
    private func videoPane(videoId: String, bounds: CGRect, alignTop: Bool) -> some View {
        let horizontalInset: CGFloat = 12
        let verticalInset: CGFloat = 4
        let availableWidth = max(0, bounds.width - (horizontalInset * 2))
        let availableHeight = max(0, bounds.height - (verticalInset * 2))
        let playerWidth = min(availableWidth, availableHeight * (16.0 / 9.0), 560)
        let playerHeight = playerWidth * (9.0 / 16.0)

        ZStack(alignment: alignTop ? .top : .center) {
            Color.clear

            videoContent(videoId)
                .frame(width: playerWidth, height: playerHeight)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.32), radius: 16, y: 6)
        }
        .padding(.horizontal, horizontalInset)
        .padding(.vertical, verticalInset)
    }

    /// Computes local video and lyric pager frames for the given bounded container size.
    ///
    /// - Portrait phones & iPhone Duo Closed Portrait stack the 16:9 video above the pager.
    /// - Landscape phones (`width >= 640 && width > height`) place the video on the left (42%) and lyrics on the right.
    /// - Unfolded iPhone Duo (`840...1000 pt` wide) splits into symmetric dual panes with a center crease gutter
    ///   so neither the video player nor the lyrics text crosses `width / 2`.
    /// - Wide iPads (`width > 1000 pt`) allocate up to `520 pt` on the left for video and the remainder for lyrics.
    static func calculateMediaPanes(
        containerSize: CGSize,
        hasVideo: Bool,
        spacing: CGFloat = 12
    ) -> PresentationMediaPanes {
        let width = containerSize.width
        let height = containerSize.height
        let gap = max(0, spacing)
        let full = CGRect(origin: .zero, size: CGSize(width: max(0, width), height: max(0, height)))

        guard width > 0, height > 0, hasVideo else {
            return PresentationMediaPanes(video: nil, pager: full)
        }

        let preferSideBySide = (width >= 640 && width > height) || width >= 840

        if preferSideBySide {
            // Unfolded dual-panel width (e.g. iPhone Duo Open at ~951 pt):
            // keep both panes clear of the center fold at width / 2.
            if width >= 840 && width <= 1000 {
                let foldGutter = max(gap, 20)
                let paneWidth = floor((width - foldGutter) / 2.0)
                if paneWidth >= 240 && height >= 160 {
                    return PresentationMediaPanes(
                        video: CGRect(x: 0, y: 0, width: paneWidth, height: height),
                        pager: CGRect(x: width - paneWidth, y: 0, width: paneWidth, height: height)
                    )
                }
            }

            let maxVideoWidth: CGFloat = width > 1000 ? 520 : 480
            let ratio: CGFloat = width > 1000 ? 0.44 : 0.42
            let videoWidth = min((width * ratio).rounded(), maxVideoWidth)
            let pagerWidth = width - videoWidth - gap

            if videoWidth >= 200 && pagerWidth >= 240 && height >= 160 {
                return PresentationMediaPanes(
                    video: CGRect(x: 0, y: 0, width: videoWidth, height: height),
                    pager: CGRect(x: videoWidth + gap, y: 0, width: pagerWidth, height: height)
                )
            }
        }

        // Stacked Portrait (iPhone Portrait, iPhone Duo Closed Portrait, iPhone Duo Open rotated 90°, iPad Portrait)
        if width >= 240 && height >= 360 {
            let horizontalInset: CGFloat = 24
            let aspectHeight = ((width - horizontalInset) * (9.0 / 16.0)).rounded() + 8
            let videoHeight = min(aspectHeight, (height * 0.42).rounded(), 315)
            let pagerHeight = height - videoHeight - gap

            if pagerHeight >= 160 {
                return PresentationMediaPanes(
                    video: CGRect(x: 0, y: 0, width: width, height: videoHeight),
                    pager: CGRect(x: 0, y: videoHeight + gap, width: width, height: pagerHeight)
                )
            }
        }

        // Very compact windows prioritize readable lyrics
        return PresentationMediaPanes(video: nil, pager: full)
    }
}
