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

    @State private var scrolledSlideID: Int? = 0
    @State private var suppressNextSlideHaptic: Bool = false
    @State private var controlsVisible: Bool = true
    @State private var showingNumberPicker: Bool = false
    @State private var showingThemeSheet: Bool = false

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

    private var slideCount: Int {
        max(1, hymn.lyrics.count)
    }

    private var currentSlideIndex: Int {
        guard !hymn.lyrics.isEmpty else { return 0 }
        return min(max(0, scrolledSlideID ?? 0), hymn.lyrics.count - 1)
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
        ZStack {
            // 1. Ambient Worship Background (Pine, Slate, or Pure Black)
            AmbientWorshipBackground()
                .ignoresSafeArea()

            // 2. Full-Screen Horizontal Paged Stanza Slides with Interactive scrollTransition
            if hymn.lyrics.isEmpty {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture {
                        toggleControls()
                    }
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 0) {
                        ForEach(Array(hymn.lyrics.enumerated()), id: \.offset) { offset, lyric in
                            PresentationSlideView(
                                lyric: lyric,
                                verseNumber: verseOrdinal(at: offset),
                                refrainLabel: currentBook?.refrainLabel,
                                theme: currentTheme,
                                reduceMotion: reduceMotion,
                                onTap: toggleControls
                            )
                            .containerRelativeFrame([.horizontal, .vertical])
                            .id(offset)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.paging)
                .scrollPosition(id: $scrolledSlideID)
                .id(hymn.id)
                .transition(.opacity)
                .ignoresSafeArea()
            }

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
    }

    // MARK: - Top Header Bar
    private var topBar: some View {
        HStack(alignment: .center, spacing: 14) {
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

// MARK: - Single Stanza / Chorus Slide with Interactive Blur, Scale & Line Cascade
private struct PresentationSlideView: View {
    @Environment(\.dsFontDesign) private var fontDesign

    let lyric: StoreLyric
    let verseNumber: Int
    let refrainLabel: String?
    let theme: WorshipTheme
    let reduceMotion: Bool
    let onTap: () -> Void

    private var isChorus: Bool {
        lyric.type == "refrain"
    }

    private var dynamicFontSize: Double {
        let count = lyric.lines.count
        if count >= 9 { return 24 }
        if count >= 7 { return 28 }
        return 32
    }

    private var dynamicLineSpacing: CGFloat {
        lyric.lines.count >= 8 ? 8 : 11
    }

    var body: some View {
        ZStack {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture(perform: onTap)

            VStack(spacing: 20) {
                if isChorus {
                    Text((refrainLabel ?? NSLocalizedString("Common.Chorus", comment: "")).uppercased())
                        .font(.system(size: 12.5, weight: .bold, design: fontDesign))
                        .tracking(2.0)
                        .foregroundStyle(theme.accentTint)
                } else {
                    Text("\(verseNumber)")
                        .font(.system(size: 14, weight: .semibold, design: fontDesign).monospacedDigit())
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
                            .lineSpacing(4)
                            .minimumScaleFactor(0.75)
                            .fixedSize(horizontal: false, vertical: true)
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
            .padding(.horizontal, 28)
            .padding(.vertical, 84)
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
