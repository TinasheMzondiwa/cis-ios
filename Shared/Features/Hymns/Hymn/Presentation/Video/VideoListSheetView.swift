//
//  VideoListSheetView.swift
//  ChristInSong
//

import SwiftUI

struct VideoListSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dsFontDesign) private var fontDesign

    let videos: [HymnVideo]
    let theme: WorshipTheme
    var selectedVideoId: String? = nil
    let onSelect: (HymnVideo) -> Void

    private let sheetSurface = Color(red: 22 / 255, green: 21 / 255, blue: 26 / 255)

    var body: some View {
        VStack(spacing: 0) {
            headerView
                .padding(.top, 20)
                .padding(.bottom, 12)

            Rectangle()
                .fill(Color.white.opacity(0.10))
                .frame(height: 1)

            if videos.isEmpty {
                emptyStateView
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(Array(videos.enumerated()), id: \.offset) { index, video in
                            VideoListRow(
                                video: video,
                                index: index,
                                theme: theme,
                                isSelected: video.youtubeId == selectedVideoId,
                                onTap: {
                                    HapticsManager.instance.trigger(.light)
                                    onSelect(video)
                                    dismiss()
                                }
                            )
                        }
                    }
                    .padding(.vertical, 12)
                    .padding(.horizontal, 12)
                }
            }

            Rectangle()
                .fill(Color.white.opacity(0.10))
                .frame(height: 1)

            Text(LocalizedStringKey("Presentation.Videos.Subtitle"))
                .font(DS.Typography.footnote(fontDesign).italic())
                .foregroundStyle(Color.white.opacity(0.60))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(sheetSurface)
    }

    private var headerView: some View {
        HStack(spacing: 10) {
            Text(LocalizedStringKey("Presentation.Videos"))
                .font(DS.Typography.cardTitle(fontDesign))
                .foregroundStyle(Color.white)

            Text("\(videos.count)")
                .font(DS.Typography.footnote(fontDesign, weight: .bold).monospacedDigit())
                .foregroundStyle(theme.accentTint)
                .padding(.horizontal, 8)
                .frame(minWidth: 24, minHeight: 24)
                .background(
                    Capsule()
                        .fill(theme.accentTint.opacity(0.18))
                )

            Spacer()

            Button {
                HapticsManager.instance.trigger(.light)
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.9))
                    .frame(width: 32, height: 32)
                    .background(
                        Circle()
                            .fill(Color.white.opacity(0.08))
                    )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("video_list_close_button")
        }
        .padding(.leading, DS.Spacing.lg)
        .padding(.trailing, 16)
    }

    private var emptyStateView: some View {
        VStack {
            Spacer(minLength: 24)
            Text(LocalizedStringKey("Presentation.Videos.Empty"))
                .font(DS.Typography.subheadline(fontDesign))
                .foregroundStyle(Color.white.opacity(0.65))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Spacer(minLength: 24)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct VideoListRow: View {
    @Environment(\.dsFontDesign) private var fontDesign

    let video: HymnVideo
    let index: Int
    let theme: WorshipTheme
    let isSelected: Bool
    let onTap: () -> Void

    private var resolvedTitle: String {
        if let title = video.title?.trimmingCharacters(in: .whitespacesAndNewlines), !title.isEmpty {
            return title
        }
        return String(
            format: NSLocalizedString("Presentation.Videos.FallbackTitle", comment: ""),
            index + 1
        )
    }

    private var metadataText: String {
        let channel = video.channelTitle?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let nonEmptyChannel = (channel?.isEmpty == false) ? channel : nil

        return [nonEmptyChannel, video.durationLabel, "YouTube"]
            .compactMap { $0 }
            .joined(separator: " · ")
    }

    var body: some View {
        Button(action: onTap) {
            HStack(alignment: .center, spacing: 14) {
                VideoThumbnailView(
                    video: video,
                    index: index
                )
                .frame(width: 136)

                VStack(alignment: .leading, spacing: 6) {
                    Text(resolvedTitle)
                        .font(DS.Typography.subheadline(fontDesign, weight: .semibold))
                        .foregroundStyle(Color.white)
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)

                    Text(metadataText)
                        .font(DS.Typography.footnote(fontDesign))
                        .foregroundStyle(Color.white.opacity(0.62))
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.white.opacity(isSelected ? 0.07 : 0.02))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(
                        isSelected ? theme.accentTint.opacity(0.75) : Color.white.opacity(0.06),
                        lineWidth: isSelected ? 1.2 : 0.8
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("video_list_item_\(index)")
    }
}

private struct VideoThumbnailView: View {
    @Environment(\.dsFontDesign) private var fontDesign

    let video: HymnVideo
    let index: Int

    private var isPreview: Bool {
        ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Group {
                if isPreview {
                    fallbackGradient
                } else if let url = video.resolvedThumbnailURL {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                        case .empty, .failure:
                            fallbackGradient
                        @unknown default:
                            fallbackGradient
                        }
                    }
                } else {
                    fallbackGradient
                }
            }
            .frame(width: 136, height: 136 * 9.0 / 16.0)
            .clipped()

            if let durationLabel = video.durationLabel {
                Text(durationLabel)
                    .font(.system(size: 11, weight: .semibold, design: fontDesign).monospacedDigit())
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(Color.black.opacity(0.74))
                    )
                    .padding(5)
            }
        }
        .frame(width: 136, height: 136 * 9.0 / 16.0)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.8)
        )
    }

    private var fallbackGradient: some View {
        let colors: [Color] = {
            switch index % 3 {
            case 0:
                return [
                    Color(red: 104 / 255, green: 84 / 255, blue: 58 / 255),
                    Color(red: 45 / 255, green: 57 / 255, blue: 43 / 255)
                ]
            case 1:
                return [
                    Color(red: 101 / 255, green: 68 / 255, blue: 45 / 255),
                    Color(red: 48 / 255, green: 37 / 255, blue: 29 / 255)
                ]
            default:
                return [
                    Color(red: 65 / 255, green: 91 / 255, blue: 74 / 255),
                    Color(red: 32 / 255, green: 53 / 255, blue: 44 / 255)
                ]
            }
        }()

        return ZStack {
            LinearGradient(
                colors: colors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Image(systemName: "play.fill")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.75))
        }
    }
}

#if DEBUG
#Preview {
    VideoListSheetView(
        videos: [
            HymnVideo(
                youtubeId: "eE9ejrgniGM",
                url: "https://youtu.be/eE9ejrgniGM",
                title: "Hymn 61 - Zvimwe ZvaJesu (Campmeeting Theme)",
                channelTitle: "Lighthouse Ensemble",
                duration: "PT4M12S"
            ),
            HymnVideo(
                youtubeId: "preview002",
                url: "https://youtu.be/preview002",
                title: "Hymn 61 - Acoustic Piano & Choir",
                channelTitle: "Zimbabwe Worship Choir",
                duration: "PT5M4S"
            ),
            HymnVideo(
                youtubeId: "preview003",
                url: "https://youtu.be/preview003",
                title: "Hymn 61 - Youth Choir & Harmonies",
                channelTitle: "SDA Youth Fellowship",
                duration: "PT3M45S"
            )
        ],
        theme: .pine,
        onSelect: { _ in }
    )
}
#endif
