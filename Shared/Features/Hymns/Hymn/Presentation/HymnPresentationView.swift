//
//  HymnPresentationView.swift
//  ChristInSong
//

import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct HymnPresentationView: View {
    @EnvironmentObject private var vm: CISAppViewModel
    @EnvironmentObject private var tunePlayer: TunePlayer
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dsFontDesign) private var fontDesign
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @Binding var hymn: StoreHymn

    @AppStorage("tv_background_theme") private var themeRaw: String = WorshipTheme.pine.rawValue
    @ObservedObject private var bannerManager = BannerManager.shared

    @State private var scrolledSlideID: Int? = 0
    @State private var suppressNextSlideHaptic: Bool = false
    @State private var controlsVisible: Bool = true
    @State private var showingNumberPicker: Bool = false
    @State private var showingThemeSheet: Bool = false

    @State private var videos: [HymnVideo] = []
    @State private var activeVideoId: String? = nil
    @State private var showingVideoListSheet: Bool = false

    private let videoService: any HymnVideoFetching

    init(
        hymn: Binding<StoreHymn>,
        videoService: any HymnVideoFetching = HymnVideoService.shared
    ) {
        self._hymn = hymn
        self.videoService = videoService
    }

    private var currentTheme: WorshipTheme {
        WorshipTheme(rawValue: themeRaw) ?? .pine
    }

    private var currentBook: StoreBook? {
        vm.allBooks.first(where: { $0.key == hymn.book }) ?? vm.selectedBook
    }

    private var hymnsInCurrentBook: [StoreHymn] {
        if let bookHymns = vm.fetchHymns(from: hymn.book), !bookHymns.isEmpty {
            return bookHymns
        }
        return vm.hymnsFromSelectedBook
    }

    private var hasTune: Bool {
        tunePlayer.hasTrack || TunePlayer.canPlayTune(bookKey: hymn.book, hymnNumber: hymn.number)
    }

    private var hasVideos: Bool {
        !videos.isEmpty
    }

    private var isVideoVisible: Bool {
        guard let activeVideoId else { return false }
        return !activeVideoId.isEmpty
    }

    private var slideCount: Int {
        max(1, hymn.lyrics.count)
    }

    private var currentSlideIndex: Int {
        guard !hymn.lyrics.isEmpty else { return 0 }
        return min(max(0, scrolledSlideID ?? 0), hymn.lyrics.count - 1)
    }

    private var hymnVideoIdentity: String {
        "\(hymn.book):\(hymn.number)"
    }

    private func verseOrdinal(at lyricOffset: Int) -> Int {
        guard lyricOffset < hymn.lyrics.count else { return 1 }
        if let explicitIndex = hymn.lyrics[lyricOffset].index, explicitIndex > 0 {
            return explicitIndex
        }
        let priorVerses = hymn.lyrics.prefix(lyricOffset + 1).filter { $0.type != "refrain" }.count
        return max(1, priorVerses)
    }

    private func loadTuneForCurrentHymn() {
        tunePlayer.load(
            bookKey: hymn.book,
            hymnNumber: hymn.number,
            title: hymn.title,
            bookTitle: currentBook?.title
        )
    }

    private func activateVideo(_ videoId: String) {
        if tunePlayer.isPlaying {
            tunePlayer.pause()
        }
        withAnimation(.easeInOut(duration: 0.28)) {
            activeVideoId = videoId
        }
        AnalyticsManager.shared.logEvent(
            "presentation_show_video",
            parameters: [
                "book": hymn.book,
                "number": hymn.number,
                "video_id": videoId
            ]
        )
    }

    private func toggleVideoPlayer() {
        if isVideoVisible {
            withAnimation(.easeInOut(duration: 0.25)) {
                activeVideoId = nil
            }
            return
        }

        guard !videos.isEmpty else { return }

        if videos.count == 1, let single = videos.first {
            activateVideo(single.youtubeId)
        } else {
            showingVideoListSheet = true
        }
    }

    private func toggleControls() {
        withAnimation(.easeInOut(duration: 0.25)) {
            controlsVisible.toggle()
        }
    }

    private func scrollToSlide(_ target: Int) {
        guard target >= 0 && target < slideCount && target != currentSlideIndex else { return }
        suppressNextSlideHaptic = true
        HapticsManager.instance.trigger(.selection)
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(response: 0.44, dampingFraction: 0.86)) {
            scrolledSlideID = target
        }
    }

    var body: some View {
        GeometryReader { windowProxy in
            let isLandscape = windowProxy.size.width > windowProxy.size.height
            let topBarInset: CGFloat = controlsVisible ? (isLandscape ? 58 : 70) : 8
            let bottomBarInset: CGFloat = controlsVisible ? (isLandscape ? 58 : 68) : 8

            ZStack {
                // 1. Ambient Worship Background (Pine, Slate, or Pure Black)
                AmbientWorshipBackground()
                    .ignoresSafeArea()

                // 2. Adaptive Video Pane + Horizontal Paged Stanza Slides
                AdaptivePresentationMediaLayout(
                    videoId: activeVideoId,
                    videoContent: { videoId in
                        YouTubeVideoPlayerView(
                            videoId: videoId,
                            accentTint: currentTheme.accentTint,
                            onPlaybackStarted: {
                                if tunePlayer.isPlaying {
                                    tunePlayer.pause()
                                }
                            }
                        )
                    },
                    pagerContent: { pagerSize in
                        if hymn.lyrics.isEmpty {
                            Color.clear
                                .contentShape(Rectangle())
                                .onTapGesture(perform: toggleControls)
                        } else {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 0) {
                                    ForEach(Array(hymn.lyrics.enumerated()), id: \.offset) { offset, lyric in
                                        PresentationSlideView(
                                            lyric: lyric,
                                            verseNumber: verseOrdinal(at: offset),
                                            refrainLabel: currentBook?.refrainLabel,
                                            theme: currentTheme,
                                            containerSize: pagerSize,
                                            reduceMotion: reduceMotion,
                                            onTap: toggleControls
                                        )
                                        .frame(width: pagerSize.width, height: pagerSize.height)
                                        .id(offset)
                                    }
                                }
                                .scrollTargetLayout()
                            }
                            .scrollTargetBehavior(.paging)
                            .scrollPosition(id: $scrolledSlideID)
                            .id(hymn.id)
                            .transition(.opacity)
                        }
                    }
                )
                .padding(.top, topBarInset)
                .padding(.bottom, bottomBarInset)
                .animation(.easeInOut(duration: 0.25), value: controlsVisible)
                .animation(.easeInOut(duration: 0.28), value: isVideoVisible)

                // 3. Top & Bottom Overlay Controls (Tap to Hide)
                VStack(spacing: 0) {
                    if controlsVisible {
                        topBar
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }

                    Spacer(minLength: 0)

                    if controlsVisible {
                        bottomBar
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
        #if os(iOS)
        .statusBarHidden(!controlsVisible)
        .persistentSystemOverlays(controlsVisible ? .automatic : .hidden)
        #endif
        .onAppear {
            scrolledSlideID = 0
            loadTuneForCurrentHymn()
            #if os(iOS)
            UIApplication.shared.isIdleTimerDisabled = true
            #endif
            AnalyticsManager.shared.logScreen(name: "HymnPresentationView")
        }
        .onDisappear {
            #if os(iOS)
            UIApplication.shared.isIdleTimerDisabled = false
            #endif
        }
        .task(id: hymnVideoIdentity) {
            let targetBook = hymn.book
            let targetNumber = hymn.number
            activeVideoId = nil
            videos = []

            let enabled = await bannerManager.resolveVideosEnabled()
            guard !Task.isCancelled, enabled else { return }

            let fetched = await videoService.fetchVideos(
                catalog: targetBook,
                number: targetNumber
            )
            guard !Task.isCancelled,
                  hymn.book == targetBook,
                  hymn.number == targetNumber else {
                return
            }
            withAnimation(.easeInOut(duration: 0.2)) {
                videos = fetched
            }
        }
        .onChange(of: scrolledSlideID) { oldValue, newValue in
            guard let newValue, oldValue != nil, oldValue != newValue else { return }
            if suppressNextSlideHaptic {
                suppressNextSlideHaptic = false
                return
            }
            HapticsManager.instance.trigger(.selection)
        }
        .onChange(of: hymn.id) { _, _ in
            suppressNextSlideHaptic = true
            scrolledSlideID = 0
            activeVideoId = nil
            showingVideoListSheet = false
            loadTuneForCurrentHymn()
        }
        .onKeyPress(.leftArrow) {
            scrollToSlide(currentSlideIndex - 1)
            return .handled
        }
        .onKeyPress(.rightArrow) {
            scrollToSlide(currentSlideIndex + 1)
            return .handled
        }
        .modifier(
            NumberPickerPresentation(
                isPresented: $showingNumberPicker,
                maxNumber: max(1, hymnsInCurrentBook.map(\.number).max() ?? hymnsInCurrentBook.count),
                availableNumbers: Set(hymnsInCurrentBook.map(\.number)),
                onSelect: { selectedNumber in
                    if let targetHymn = hymnsInCurrentBook.first(where: { $0.number == selectedNumber }) {
                        AnalyticsManager.shared.logEvent(
                            "presentation_go_to_hymn",
                            parameters: ["number": selectedNumber]
                        )
                        suppressNextSlideHaptic = true
                        withAnimation(.easeInOut(duration: 0.3)) {
                            scrolledSlideID = 0
                            hymn = targetHymn
                        }
                    }
                }
            )
        )
        .sheet(isPresented: $showingThemeSheet) {
            PresentationThemeSheetView()
        }
        .sheet(isPresented: $showingVideoListSheet) {
            VideoListSheetView(
                videos: videos,
                theme: currentTheme,
                selectedVideoId: activeVideoId,
                onSelect: { selectedVideo in
                    activateVideo(selectedVideo.youtubeId)
                }
            )
        }
    }

    // MARK: - Top Header Bar
    private var topBar: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(hymn.number) · \(hymn.title)")
                    .font(AppTypeface.garamond.font(size: 19, weight: .bold))
                    .foregroundStyle(Color.white)
                    .lineLimit(1)
                    .contentTransition(.numericText())

                if let bookTitle = currentBook?.title {
                    Text(bookTitle)
                        .font(DS.Typography.footnote(fontDesign, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.62))
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 8)

            if hasVideos {
                Button {
                    HapticsManager.instance.trigger(.toggleSwitch)
                    toggleVideoPlayer()
                } label: {
                    FeaturedVideoIconView()
                        .frame(width: 20, height: 20)
                        .foregroundStyle(Color.white.opacity(0.95))
                        .frame(width: 38, height: 38)
                        .background(
                            Circle()
                                .fill(
                                    isVideoVisible
                                        ? currentTheme.accentTint.opacity(0.28)
                                        : Color.white.opacity(0.11)
                                )
                        )
                        .overlay(
                            Circle()
                                .strokeBorder(
                                    isVideoVisible
                                        ? currentTheme.accentTint.opacity(0.35)
                                        : Color.white.opacity(0.14),
                                    lineWidth: 1
                                )
                        )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("presentation_video_button")
                .accessibilityLabel(
                    Text(
                        LocalizedStringKey(
                            isVideoVisible ? "Presentation.HideVideo" : "Presentation.ShowVideo"
                        )
                    )
                )
                .transition(.scale.combined(with: .opacity))
            }

            Button {
                HapticsManager.instance.trigger(.light)
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.92))
                    .frame(width: 38, height: 38)
                    .background(
                        Circle()
                            .fill(Color.white.opacity(0.11))
                    )
                    .overlay(
                        Circle()
                            .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("presentation_close_button")
        }
        .padding(.horizontal, DS.Spacing.lg)
        .padding(.top, 12)
        .padding(.bottom, 8)
    }

    // MARK: - Bottom Controls Bar
    private var bottomBar: some View {
        HStack(alignment: .center) {
            // Bottom-Left: Play / Pause Tune with Circular Progress Ring
            if hasTune {
                PresentationTuneButton(
                    tunePlayer: tunePlayer,
                    theme: currentTheme
                )
            } else {
                Color.clear
                    .frame(width: 44, height: 44)
            }

            Spacer(minLength: 12)

            // Bottom-Center: Slide Progress Pill with Animated Active Capsule
            slideProgressPill

            Spacer(minLength: 12)

            // Bottom-Right: Overflow Menu (Go to Hymn + Background theme)
            Menu {
                Button {
                    HapticsManager.instance.trigger(.light)
                    showingNumberPicker = true
                } label: {
                    Label(
                        LocalizedStringKey("NumberPicker.Title"),
                        systemImage: "circle.grid.3x3.fill"
                    )
                }

                Button {
                    HapticsManager.instance.trigger(.light)
                    showingThemeSheet = true
                } label: {
                    Label(
                        LocalizedStringKey("Presentation.BackgroundTheme"),
                        systemImage: "paintpalette.fill"
                    )
                }
            } label: {
                Image(systemName: "ellipsis")
                    .rotationEffect(.degrees(90))
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.white)
                    .frame(width: 44, height: 44)
                    .background(
                        Circle()
                            .fill(Color.black.opacity(0.28))
                    )
                    .overlay(
                        Circle()
                            .stroke(Color.white.opacity(0.18), lineWidth: 1.5)
                    )
            }
            .accessibilityIdentifier("presentation_more_menu")
        }
        .padding(.horizontal, DS.Spacing.lg)
        .padding(.bottom, 14)
    }

    @ViewBuilder
    private var slideProgressPill: some View {
        if slideCount <= 16 {
            HStack(spacing: slideCount > 10 ? 5 : 7) {
                ForEach(0..<slideCount, id: \.self) { index in
                    let isActive = (index == currentSlideIndex)
                    Button {
                        scrollToSlide(index)
                    } label: {
                        Capsule()
                            .fill(isActive ? currentTheme.accentTint : Color.white.opacity(0.28))
                            .frame(width: isActive ? 16 : 6.5, height: 6.5)
                            .animation(.spring(response: 0.35, dampingFraction: 0.8), value: currentSlideIndex)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                Capsule()
                    .fill(Color.black.opacity(0.28))
            )
            .overlay(
                Capsule()
                    .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
            )
        } else {
            Text("\(currentSlideIndex + 1) / \(slideCount)")
                .font(DS.Typography.footnote(fontDesign, weight: .semibold).monospacedDigit())
                .foregroundStyle(currentTheme.accentTint)
                .contentTransition(.numericText())
                .animation(.snappy(duration: 0.25), value: currentSlideIndex)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(Color.black.opacity(0.28))
                )
                .overlay(
                    Capsule()
                        .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
                )
        }
    }
}

// MARK: - Featured Video Icon (Matches cis-android ic_featured_video.xml)
private struct FeaturedVideoIconView: View {
    var body: some View {
        Canvas { context, size in
            let sx = size.width / 24.0
            let sy = size.height / 24.0

            // Outer screen outline (x: 2..22 -> inset stroke at 3..21, y: 4..20 -> inset stroke at 5..19)
            let outerRect = CGRect(
                x: 3.0 * sx,
                y: 5.0 * sy,
                width: 18.0 * sx,
                height: 14.0 * sy
            )
            let outerPath = Path(
                roundedRect: outerRect,
                cornerRadius: 1.5 * min(sx, sy),
                style: .continuous
            )
            context.stroke(
                outerPath,
                with: .foreground,
                lineWidth: 1.9 * min(sx, sy)
            )

            // Top-left featured video inset (x: 5..14, y: 7..14)
            let innerRect = CGRect(
                x: 5.2 * sx,
                y: 7.2 * sy,
                width: 8.6 * sx,
                height: 6.6 * sy
            )
            let innerPath = Path(
                roundedRect: innerRect,
                cornerRadius: 1.1 * min(sx, sy),
                style: .continuous
            )
            context.fill(innerPath, with: .foreground)
        }
    }
}

// MARK: - Circular Tune Playback Button with Clockwise Progress Ring
private struct PresentationTuneButton: View {
    @ObservedObject var tunePlayer: TunePlayer
    let theme: WorshipTheme

    private var clampedProgress: CGFloat {
        guard tunePlayer.hasTrack else { return 0 }
        return CGFloat(min(max(tunePlayer.progress, 0), 1))
    }

    var body: some View {
        Button {
            HapticsManager.instance.trigger(.light)
            if tunePlayer.isPlaying {
                tunePlayer.pause()
            } else {
                tunePlayer.play()
            }
        } label: {
            ZStack {
                Circle()
                    .fill(Color.black.opacity(0.28))

                Circle()
                    .stroke(Color.white.opacity(0.18), lineWidth: 1.5)

                if clampedProgress > 0 {
                    Circle()
                        .trim(from: 0, to: clampedProgress)
                        .stroke(
                            theme.accentTint,
                            style: StrokeStyle(lineWidth: 2.2, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(.linear(duration: 0.12), value: clampedProgress)
                }

                if tunePlayer.isDownloadingSoundBank {
                    ProgressView()
                        .tint(.white)
                        .scaleEffect(0.85)
                } else {
                    Image(systemName: tunePlayer.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(
                            tunePlayer.isSoundBankReady
                                ? Color.white
                                : Color.white.opacity(0.45)
                        )
                        .offset(x: tunePlayer.isPlaying ? 0 : 1)
                        .contentTransition(.symbolEffect(.replace))
                }
            }
            .frame(width: 44, height: 44)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .disabled(!tunePlayer.isSoundBankReady && !tunePlayer.isDownloadingSoundBank)
        .accessibilityIdentifier("presentation_play_button")
        .accessibilityLabel(
            Text(LocalizedStringKey(tunePlayer.isPlaying ? "Tune.Pause" : "Tune.Play"))
        )
        .accessibilityValue(
            clampedProgress > 0 ? Text("\(Int(clampedProgress * 100))%") : Text("")
        )
    }
}

// MARK: - Single Stanza / Chorus Slide with Adaptive Sizing & Interactive Line Cascade
private struct PresentationSlideView: View {
    @Environment(\.dsFontDesign) private var fontDesign

    let lyric: StoreLyric
    let verseNumber: Int
    let refrainLabel: String?
    let theme: WorshipTheme
    let containerSize: CGSize
    let reduceMotion: Bool
    let onTap: () -> Void

    private var isChorus: Bool {
        lyric.type == "refrain"
    }

    private var isCompactHeight: Bool {
        containerSize.height > 0 && containerSize.height < 360
    }

    private var verticalPadding: CGFloat {
        if containerSize.height <= 0 { return 36 }
        if containerSize.height < 280 { return 8 }
        if containerSize.height < 380 { return 14 }
        if containerSize.height < 520 { return 24 }
        return 44
    }

    private var headerSpacing: CGFloat {
        isCompactHeight ? 10 : 18
    }

    private var dynamicFontSize: Double {
        let count = max(1, lyric.lines.count)
        let baseSize: Double
        if count >= 9 {
            baseSize = 24
        } else if count >= 7 {
            baseSize = 28
        } else {
            baseSize = 32
        }

        guard containerSize.height > 0 else { return baseSize }

        let usableWidth = max(200, min(containerSize.width - 48, 680))
        // Estimate wrapped visual lines for narrower panes (e.g. side-by-side or iPhone Duo Closed)
        let approxCharsPerLine = max(18.0, Double(usableWidth) / (baseSize * 0.46))
        let estimatedVisualLines = lyric.lines.reduce(0) { sum, line in
            let wraps = max(1, Int(ceil(Double(max(1, line.count)) / approxCharsPerLine)))
            return sum + wraps
        }

        let headerAllowance: CGFloat = isCompactHeight ? 28 : 38
        let usableHeight = max(100, containerSize.height - (verticalPadding * 2) - headerAllowance)
        let totalSpacing = CGFloat(max(0, count - 1)) * dynamicLineSpacing
        let heightPerVisualLine = Double(max(60, usableHeight - totalSpacing)) / Double(max(1, estimatedVisualLines))
        let heightFittedSize = floor(heightPerVisualLine / 1.32)

        return min(baseSize, max(16.0, heightFittedSize))
    }

    private var dynamicLineSpacing: CGFloat {
        if isCompactHeight {
            return lyric.lines.count >= 7 ? 4 : 6
        }
        return lyric.lines.count >= 8 ? 8 : 11
    }

    var body: some View {
        ZStack {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture(perform: onTap)

            VStack(spacing: headerSpacing) {
                if isChorus {
                    Text((refrainLabel ?? NSLocalizedString("Common.Chorus", comment: "")).uppercased())
                        .font(.system(size: isCompactHeight ? 11.5 : 12.5, weight: .bold, design: fontDesign))
                        .tracking(2.0)
                        .foregroundStyle(theme.accentTint)
                } else {
                    Text("\(verseNumber)")
                        .font(.system(size: isCompactHeight ? 12.5 : 14, weight: .semibold, design: fontDesign).monospacedDigit())
                        .foregroundStyle(theme.accentTint)
                        .contentTransition(.numericText())
                }

                VStack(spacing: dynamicLineSpacing) {
                    ForEach(Array(lyric.lines.enumerated()), id: \.offset) { lineIndex, line in
                        Text(line)
                            .font(
                                AppTypeface.garamond.font(
                                    size: dynamicFontSize,
                                    weight: .regular,
                                    italic: isChorus
                                )
                            )
                            .foregroundStyle(isChorus ? theme.chorusTextTint : Color.white)
                            .multilineTextAlignment(.center)
                            .lineSpacing(isCompactHeight ? 2 : 4)
                            .minimumScaleFactor(0.65)
                            .scrollTransition(.interactive, axis: .horizontal) { view, phase in
                                let p = phase.value
                                let d = abs(p)
                                return view
                                    .offset(
                                        x: reduceMotion ? 0 : (p * CGFloat(lineIndex) * 11),
                                        y: reduceMotion ? 0 : (d * CGFloat(lineIndex) * 2.5)
                                    )
                                    .opacity(
                                        reduceMotion
                                            ? 1.0
                                            : (1.0 - min(0.45, Double(d) * Double(lineIndex) * 0.08))
                                    )
                            }
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, verticalPadding)
            .frame(maxWidth: 680)
            .allowsHitTesting(false)
            .scrollTransition(.interactive, axis: .horizontal) { view, phase in
                let d = min(1.0, abs(phase.value))
                return view
                    .scaleEffect(reduceMotion ? 1.0 : (1.0 - (d * 0.08)))
                    .blur(radius: reduceMotion ? 0 : (d * 6.5))
                    .opacity(1.0 - (d * 0.72))
            }
        }
    }
}

#if DEBUG
#Preview {
    HymnPresentationView(
        hymn: .constant(CISAppViewModel.sample.hymnsFromSelectedBook.first!)
    )
    .environmentObject(CISAppViewModel.sample)
    .environmentObject(TunePlayer())
}
#endif
