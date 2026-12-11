//
//  HymnListRow.swift
//  ChristInSong
//
//  Created by Tinashe Mzondiwa on 2026-12-11.
//

import SwiftUI

struct HymnListRow: View {
    @Environment(\.dsFontDesign) private var fontDesign

    let hymn: StoreHymn
    var sortByNumber: Bool = true

    var body: some View {
        HStack(spacing: 12) {
            if sortByNumber {
                numberBadge
            }

            Text(hymn.title)
                .font(DS.Typography.rowTitle(fontDesign, weight: .semibold))
                .foregroundStyle(DS.Colors.textPrimary)
                .lineLimit(1)

            Spacer(minLength: 4)

            if !sortByNumber {
                numberBadge
            }
        }
        .padding(.vertical, 3)
    }

    private var numberBadge: some View {
        Text("\(hymn.number)")
            .font(DS.Typography.footnote(fontDesign, weight: .semibold).monospacedDigit())
            .foregroundStyle(DS.Colors.textSecondary)
            .frame(minWidth: 34)
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(DS.Colors.cardElevated)
            )
    }
}

#if DEBUG
#Preview("Dark Mode") {
    VStack(spacing: 12) {
        ForEach(CISAppViewModel.sample.hymnsFromSelectedBook) { hymn in
            DSCard(padding: 14) {
                HymnListRow(hymn: hymn, sortByNumber: true)
            }
        }

        if let first = CISAppViewModel.sample.hymnsFromSelectedBook.first {
            DSCard(padding: 14) {
                HymnListRow(hymn: first, sortByNumber: false)
            }
        }
    }
    .padding(20)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(DS.Colors.canvas)
    .preferredColorScheme(.dark)
}

#Preview("Light Mode") {
    VStack(spacing: 12) {
        ForEach(CISAppViewModel.sample.hymnsFromSelectedBook) { hymn in
            DSCard(padding: 14) {
                HymnListRow(hymn: hymn, sortByNumber: true)
            }
        }
    }
    .padding(20)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(DS.Colors.canvas)
    .preferredColorScheme(.light)
}
#endif
