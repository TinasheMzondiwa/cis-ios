//
//  SearchResultCardView.swift
//  ChristInSong
//
//  Created by Tinashe Mzondiwa on 2026-12-10.
//

import SwiftUI

struct SearchResultCardView: View {
    @Environment(\.dsFontDesign) private var fontDesign

    let hymn: StoreHymn
    let query: String
    var refrainLabel: String? = nil

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var isNumberMatch: Bool {
        !trimmedQuery.isEmpty && trimmedQuery.isDigits() && "\(hymn.number)".starts(with: trimmedQuery)
    }

    private var lyricPreview: HymnSearchPreview {
        hymn.searchLyricPreview(matching: query, refrainLabel: refrainLabel)
    }

    var body: some View {
        DSCard(padding: DS.Spacing.md, radius: DS.Radius.card) {
            HStack(alignment: .top, spacing: 12) {
                numberBadge
                    .padding(.top, 1)

                VStack(alignment: .leading, spacing: 5) {
                    HStack(alignment: .center, spacing: 8) {
                        Text(
                            hymn.title.highlightedForSearch(
                                query: query,
                                baseColor: DS.Colors.textPrimary,
                                highlightColor: DS.Colors.accent
                            )
                        )
                        .font(DS.Typography.cardTitle(fontDesign))
                        .lineLimit(1)

                        Spacer(minLength: 4)

                        if let sectionLabel = lyricPreview.sectionLabel {
                            Text(sectionLabel)
                                .font(DS.Typography.footnote(fontDesign, weight: .medium))
                                .foregroundStyle(DS.Colors.textTertiary)
                                .lineLimit(1)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(
                                    Capsule()
                                        .fill(DS.Colors.cardElevated)
                                )
                        }

                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(DS.Colors.textTertiary)
                    }

                    if !lyricPreview.lines.isEmpty {
                        Text(
                            lyricPreview.text.highlightedForSearch(
                                query: query,
                                baseColor: DS.Colors.textSecondary,
                                baseFont: DS.Typography.subheadline(fontDesign),
                                highlightColor: DS.Colors.accent,
                                highlightFont: DS.Typography.subheadline(fontDesign, weight: .semibold)
                            )
                        )
                        .font(DS.Typography.subheadline(fontDesign))
                        .lineSpacing(2.5)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var numberBadge: some View {
        Text("\(hymn.number)")
            .font(DS.Typography.footnote(fontDesign, weight: .semibold).monospacedDigit())
            .foregroundStyle(isNumberMatch ? DS.Colors.accent : DS.Colors.textSecondary)
            .frame(minWidth: 36)
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(isNumberMatch ? DS.Colors.accentSoft : DS.Colors.cardElevated)
            )
    }
}

#if DEBUG
#Preview("Dark Mode") {
    VStack(spacing: 10) {
        if let sampleHymn = CISAppViewModel.sample.hymnsFromSelectedBook.first {
            SearchResultCardView(
                hymn: sampleHymn,
                query: "fairer than day"
            )

            SearchResultCardView(
                hymn: sampleHymn,
                query: "beautiful shore",
                refrainLabel: "Chorus"
            )

            SearchResultCardView(
                hymn: sampleHymn,
                query: "428"
            )
        }
    }
    .padding(20)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(DS.Colors.canvas)
    .preferredColorScheme(.dark)
}

#Preview("Light Mode") {
    VStack(spacing: 10) {
        if let sampleHymn = CISAppViewModel.sample.hymnsFromSelectedBook.first {
            SearchResultCardView(
                hymn: sampleHymn,
                query: "fairer than day"
            )

            SearchResultCardView(
                hymn: sampleHymn,
                query: "beautiful shore",
                refrainLabel: "Chorus"
            )
        }
    }
    .padding(20)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(DS.Colors.canvas)
    .preferredColorScheme(.light)
}
#endif
