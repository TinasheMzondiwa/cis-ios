//
//  HymnPreviewCardView.swift
//  ChristInSong
//
//  Created by Tinashe Mzondiwa on 2026-12-11.
//

import SwiftUI

struct HymnCardPreviewContent: Equatable {
    struct VerseBlock: Equatable {
        let number: Int
        let lines: [String]
    }

    let primaryVerse: VerseBlock?
    let refrainLines: [String]?
    let secondaryVerse: VerseBlock?
    let totalVerseCount: Int
    let remainingVerseCount: Int
    let subtitle: String?
    let stanzaRangeLabel: String?

    init(hymn: StoreHymn) {
        let cleanedVerses: [VerseBlock] = hymn.lyrics
            .filter { $0.type != "refrain" }
            .enumerated()
            .compactMap { offset, lyric in
                let validLines = lyric.lines
                    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .filter { !$0.isEmpty }
                guard !validLines.isEmpty else { return nil }
                let resolvedIndex = (lyric.index ?? 0) > 0 ? (lyric.index ?? (offset + 1)) : (offset + 1)
                return VerseBlock(number: resolvedIndex, lines: validLines)
            }

        let firstRefrainLines: [String]? = hymn.lyrics
            .first(where: { $0.type == "refrain" })
            .flatMap { lyric in
                let validLines = lyric.lines
                    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .filter { !$0.isEmpty }
                return validLines.isEmpty ? nil : validLines
            }

        self.totalVerseCount = cleanedVerses.count
        self.primaryVerse = cleanedVerses.first

        if let firstRefrainLines {
            self.refrainLines = firstRefrainLines
            self.secondaryVerse = nil
            self.remainingVerseCount = max(0, cleanedVerses.count - (cleanedVerses.isEmpty ? 0 : 1))
        } else if cleanedVerses.count >= 2, (cleanedVerses.first?.lines.count ?? 0) <= 4 {
            self.refrainLines = nil
            self.secondaryVerse = cleanedVerses[1]
            self.remainingVerseCount = max(0, cleanedVerses.count - 2)
        } else {
            self.refrainLines = nil
            self.secondaryVerse = nil
            self.remainingVerseCount = max(0, cleanedVerses.count - (cleanedVerses.isEmpty ? 0 : 1))
        }

        var subtitleParts: [String] = []
        if let english = hymn.titleEnglish?.trimmingCharacters(in: .whitespacesAndNewlines), !english.isEmpty {
            subtitleParts.append(english)
        }
        if let refs = hymn.hymnalReferences?.trimmingCharacters(in: .whitespacesAndNewlines), !refs.isEmpty {
            subtitleParts.append(refs)
        }
        self.subtitle = subtitleParts.isEmpty ? nil : subtitleParts.joined(separator: " · ")

        if cleanedVerses.count > 1 {
            let firstNum = cleanedVerses.first?.number ?? 1
            let lastNum = cleanedVerses.last?.number ?? cleanedVerses.count
            self.stanzaRangeLabel = "v. \(firstNum)–\(lastNum)"
        } else if let only = cleanedVerses.first {
            self.stanzaRangeLabel = "v. \(only.number)"
        } else {
            self.stanzaRangeLabel = nil
        }
    }
}

struct HymnPreviewCardView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dsFontDesign) private var fontDesign
    @AppStorage("hymnalTypeface") private var selectedFontRaw: String = AppTypeface.defaultTypeface.rawValue

    let hymn: StoreHymn
    var book: StoreBook? = nil

    private var colors: HymnColors {
        HymnColors(scheme: colorScheme)
    }

    private var typeface: AppTypeface {
        AppTypeface(rawValue: selectedFontRaw) ?? .defaultTypeface
    }

    private var previewContent: HymnCardPreviewContent {
        HymnCardPreviewContent(hymn: hymn)
    }

    private var hasPlayableTune: Bool {
        TunePlayer.canPlayTune(bookKey: hymn.book, hymnNumber: hymn.number)
    }

    private var resolvedRefrainLabel: String {
        if let label = book?.refrainLabel?.trimmingCharacters(in: .whitespacesAndNewlines), !label.isEmpty {
            return label
        }
        return NSLocalizedString("Hymn.Chorus", comment: "")
    }

    var body: some View {
        let content = previewContent

        VStack(alignment: .leading, spacing: 14) {
            // 1. Metadata Bar
            HStack(spacing: 8) {
                Text("#\(hymn.number.formatted())")
                    .font(DS.Typography.footnote(fontDesign, weight: .semibold).monospacedDigit())
                    .foregroundStyle(colors.onSurfaceVariant)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(colors.surfaceVariant)
                    )

                if let bookTitle = book?.title, !bookTitle.isEmpty {
                    Text(bookTitle)
                        .font(DS.Typography.footnote(fontDesign, weight: .medium))
                        .foregroundStyle(DS.Colors.textSecondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                if hasPlayableTune {
                    Image(systemName: "music.note")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(DS.Colors.accent)
                        .frame(width: 24, height: 24)
                        .background(
                            Circle()
                                .fill(DS.Colors.accentSoft)
                        )
                }

                if let stanzaRangeLabel = content.stanzaRangeLabel {
                    Text(stanzaRangeLabel)
                        .font(DS.Typography.footnote(fontDesign, weight: .medium).monospacedDigit())
                        .foregroundStyle(DS.Colors.textTertiary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            Capsule()
                                .fill(DS.Colors.cardElevated)
                        )
                }
            }

            // 2. Title & Optional Subtitle / Cross-References
            VStack(alignment: .leading, spacing: 4) {
                Text(hymn.title)
                    .font(typeface.font(size: 21, weight: .bold))
                    .foregroundStyle(DS.Colors.textPrimary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)

                if let subtitle = content.subtitle {
                    Text(subtitle)
                        .font(typeface.font(size: 14.5, weight: .medium))
                        .foregroundStyle(DS.Colors.textSecondary)
                        .lineLimit(1)
                }
            }

            Rectangle()
                .fill(DS.Colors.cardBorder)
                .frame(height: 1)

            // 3. Stanza Content Preview
            VStack(alignment: .leading, spacing: 14) {
                if let primaryVerse = content.primaryVerse {
                    versePreviewRow(verse: primaryVerse, maxLines: 6)
                }

                if let refrainLines = content.refrainLines {
                    chorusPreviewCard(lines: refrainLines)
                } else if let secondaryVerse = content.secondaryVerse {
                    versePreviewRow(verse: secondaryVerse, maxLines: 4)
                }
            }

            // 4. Remaining Verses Indicator
            if content.remainingVerseCount > 0 {
                HStack(spacing: 6) {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 11, weight: .bold))

                    Text(
                        String(
                            format: NSLocalizedString("HymnPreview.MoreVerses", comment: ""),
                            content.remainingVerseCount
                        )
                    )
                    .font(DS.Typography.footnote(fontDesign, weight: .medium))
                }
                .foregroundStyle(DS.Colors.textTertiary)
                .padding(.top, 2)
            }
        }
        .padding(18)
        .frame(width: 340, alignment: .leading)
        .background(DS.Colors.card)
    }

    @ViewBuilder
    private func versePreviewRow(verse: HymnCardPreviewContent.VerseBlock, maxLines: Int) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(verse.number)")
                .font(.system(size: 12, weight: .bold, design: fontDesign).monospacedDigit())
                .foregroundStyle(colors.onSurfaceVariant)
                .frame(width: 24, height: 24)
                .background(
                    Circle()
                        .fill(colors.surfaceVariant)
                )
                .padding(.top, 1)

            Text(verse.lines.joined(separator: "\n"))
                .font(typeface.font(size: 17, weight: .regular))
                .foregroundStyle(colors.onBackground)
                .lineSpacing(4)
                .lineLimit(maxLines)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    private func chorusPreviewCard(lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "music.note")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(colors.onSecondaryContainer)
                    .frame(width: 20, height: 20)
                    .background(
                        Circle()
                            .fill(colors.secondaryContainer)
                    )

                Text(resolvedRefrainLabel)
                    .font(typeface.font(size: 13.5, weight: .semibold))
                    .foregroundStyle(colors.onSurfaceVariant)
            }

            HStack(spacing: 0) {
                RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                    .fill(colors.onSecondaryContainer)
                    .frame(width: 3.5)
                    .padding(.vertical, 9)
                    .padding(.leading, 9)

                Text(lines.joined(separator: "\n"))
                    .font(typeface.font(size: 16.5, weight: .regular))
                    .foregroundStyle(colors.onSecondaryContainer)
                    .lineSpacing(3.5)
                    .lineLimit(4)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 11)

                Spacer(minLength: 0)
            }
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(colors.secondaryContainer)
            )
        }
        .padding(.leading, 22)
    }
}

// MARK: - Quick Actions State & Reusable Context Menu Modifiers

struct HymnQuickActionState {
    var hymnToPresent: StoreHymn? = nil
    var hymnForCollection: StoreHymn? = nil
}

private struct HymnPreviewContextMenuModifier: ViewModifier {
    let hymn: StoreHymn
    let book: StoreBook?
    @Binding var quickActions: HymnQuickActionState
    var onRemove: (() -> Void)? = nil

    func body(content: Content) -> some View {
        content
            .contextMenu {
                Button {
                    HapticsManager.instance.trigger(.buttonPress)
                    AnalyticsManager.shared.logEvent(
                        "click_present_hymn",
                        parameters: ["number": hymn.number, "source": "context_menu"]
                    )
                    quickActions.hymnToPresent = hymn
                } label: {
                    Label(LocalizedStringKey("Hymn.Present"), systemImage: "play.rectangle")
                }

                Button {
                    HapticsManager.instance.trigger(.buttonPress)
                    AnalyticsManager.shared.logEvent(
                        "click_add_hymn_to_collection",
                        parameters: ["source": "context_menu"]
                    )
                    quickActions.hymnForCollection = hymn
                } label: {
                    Label(LocalizedStringKey("Collections.Add"), systemImage: "text.badge.plus")
                }

                ShareLink(item: hymn.shareText(refrainLabel: book?.refrainLabel)) {
                    Label(LocalizedStringKey("Hymn.ShareText"), systemImage: "square.and.arrow.up")
                }

                if let onRemove {
                    Divider()

                    Button(role: .destructive) {
                        HapticsManager.instance.trigger(.heavy)
                        onRemove()
                    } label: {
                        Label(LocalizedStringKey("Collections.RemoveHymn"), systemImage: "trash")
                    }
                }
            } preview: {
                HymnPreviewCardView(hymn: hymn, book: book)
            }
    }
}

private struct HymnQuickActionsHostModifier: ViewModifier {
    @EnvironmentObject private var tunePlayer: TunePlayer
    @Binding var state: HymnQuickActionState
    @State private var didAddHymnToCollection = false

    private var isPresentingBinding: Binding<Bool> {
        Binding(
            get: { state.hymnToPresent != nil },
            set: { isPresented in
                if !isPresented {
                    state.hymnToPresent = nil
                }
            }
        )
    }

    func body(content: Content) -> some View {
        content
            .sheet(item: $state.hymnForCollection, onDismiss: {
                guard didAddHymnToCollection else { return }
                didAddHymnToCollection = false
                ReviewPromptManager.shared.requestReviewIfEligible(
                    trigger: .addedToCollection,
                    isAudioPlaying: { tunePlayer.isPlaying }
                )
            }) { targetHymn in
                AddToCollectionView(hymn: targetHymn) {
                    didAddHymnToCollection = true
                }
            }
            #if os(iOS)
            .fullScreenCover(isPresented: isPresentingBinding, onDismiss: {
                ReviewPromptManager.shared.requestReviewIfEligible(
                    trigger: .presentationCompleted,
                    isAudioPlaying: { tunePlayer.isPlaying }
                )
            }) {
                if let initialHymn = state.hymnToPresent {
                    HymnPresentationView(
                        hymn: Binding(
                            get: { state.hymnToPresent ?? initialHymn },
                            set: { state.hymnToPresent = $0 }
                        )
                    )
                }
            }
            #else
            .sheet(isPresented: isPresentingBinding, onDismiss: {
                ReviewPromptManager.shared.requestReviewIfEligible(
                    trigger: .presentationCompleted,
                    isAudioPlaying: { tunePlayer.isPlaying }
                )
            }) {
                if let initialHymn = state.hymnToPresent {
                    HymnPresentationView(
                        hymn: Binding(
                            get: { state.hymnToPresent ?? initialHymn },
                            set: { state.hymnToPresent = $0 }
                        )
                    )
                    .frame(minWidth: 640, minHeight: 520)
                }
            }
            #endif
    }
}

extension View {
    func hymnPreviewContextMenu(
        hymn: StoreHymn,
        book: StoreBook?,
        quickActions: Binding<HymnQuickActionState>,
        onRemove: (() -> Void)? = nil
    ) -> some View {
        modifier(
            HymnPreviewContextMenuModifier(
                hymn: hymn,
                book: book,
                quickActions: quickActions,
                onRemove: onRemove
            )
        )
    }

    func hymnQuickActionsHost(state: Binding<HymnQuickActionState>) -> some View {
        modifier(HymnQuickActionsHostModifier(state: state))
    }
}

#if DEBUG
private enum HymnPreviewSamples {
    static let book = StoreBook(
        key: "english",
        language: "English",
        title: "Christ In Song",
        isSelected: true,
        refrainLabel: "Chorus"
    )

    static let multiVerseChorusHymn = StoreHymn(
        id: UUID(),
        title: "Sweet By And By",
        lyrics: [
            StoreLyric(type: "verse", index: 1, lines: [
                "There’s a land that is fairer than day,",
                "And by faith we can see it afar;",
                "For the Father waits over the way",
                "To prepare us a dwelling place there."
            ]),
            StoreLyric(type: "refrain", index: nil, lines: [
                "In the sweet by and by,",
                "We shall meet on that beautiful shore."
            ]),
            StoreLyric(type: "verse", index: 2, lines: [
                "We shall sing on that beautiful shore",
                "The melodious songs of the blest,"
            ]),
            StoreLyric(type: "verse", index: 3, lines: [
                "To our bountiful Father above,",
                "We will offer our tribute of praise"
            ])
        ],
        book: "english",
        number: 1,
        titleEnglish: "By and by, sweet",
        hymnalReferences: "CIS 23 (1990)"
    )

    static let versesOnlyHymn = StoreHymn(
        id: UUID(),
        title: "Praise to the Lord",
        lyrics: [
            StoreLyric(type: "verse", index: 1, lines: [
                "Praise to the Lord, the Almighty,",
                "the King of creation!"
            ]),
            StoreLyric(type: "verse", index: 2, lines: [
                "Praise to the Lord, who o’er all things",
                "so wondrously reigneth,"
            ]),
            StoreLyric(type: "verse", index: 3, lines: [
                "Praise to the Lord, who doth prosper",
                "thy work and defend thee;"
            ])
        ],
        book: "sdah",
        number: 1,
        titleEnglish: nil,
        hymnalReferences: nil
    )
}

#Preview("Dark Mode — With Chorus") {
    ScrollView {
        VStack(spacing: 20) {
            HymnPreviewCardView(
                hymn: HymnPreviewSamples.multiVerseChorusHymn,
                book: HymnPreviewSamples.book
            )
            .clipShape(RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                    .strokeBorder(DS.Colors.cardBorder, lineWidth: 1)
            )

            HymnPreviewCardView(
                hymn: HymnPreviewSamples.versesOnlyHymn,
                book: StoreBook(key: "sdah", language: "English", title: "SDA Hymnal", isSelected: false)
            )
            .clipShape(RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                    .strokeBorder(DS.Colors.cardBorder, lineWidth: 1)
            )
        }
        .padding(24)
        .frame(maxWidth: .infinity)
    }
    .background(DS.Colors.canvas)
    .preferredColorScheme(.dark)
}

#Preview("Light Mode — With Chorus") {
    VStack {
        HymnPreviewCardView(
            hymn: HymnPreviewSamples.multiVerseChorusHymn,
            book: HymnPreviewSamples.book
        )
        .clipShape(RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                .strokeBorder(DS.Colors.cardBorder, lineWidth: 1)
        )
    }
    .padding(24)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(DS.Colors.canvas)
    .preferredColorScheme(.light)
}
#endif
