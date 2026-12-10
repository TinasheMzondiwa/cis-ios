//
//  DSRow.swift
//  ChristInSong
//

import SwiftUI

struct DSIconBadge: View {
    enum Style {
        /// Clean monochrome glyph matching AppScope Settings rows.
        case plain
        /// Soft-tinted circular/squircle badge matching AppScope Dashboard & Workspace rows.
        case tinted(Color = DS.Colors.accent)
    }

    let systemName: String
    var style: Style = .plain

    var body: some View {
        switch style {
        case .plain:
            Image(systemName: systemName)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(DS.Colors.textPrimary)
                .frame(width: 28, height: 28, alignment: .center)
        case .tinted(let tint):
            ZStack {
                Circle()
                    .fill(tint == DS.Colors.accent ? DS.Colors.accentSoft : tint.opacity(0.15))
                    .frame(width: 34, height: 34)

                Image(systemName: systemName)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(tint)
            }
        }
    }
}

struct DSRow: View {
    enum Accessory {
        case none
        case chevron
        case value(String, showChevron: Bool = true)
        case pill(String)
    }

    @Environment(\.dsFontDesign) private var fontDesign

    let title: LocalizedStringKey
    var subtitle: String? = nil
    var systemImage: String? = nil
    var iconStyle: DSIconBadge.Style = .plain
    var accessory: Accessory = .chevron

    var body: some View {
        HStack(spacing: 14) {
            if let systemImage {
                DSIconBadge(systemName: systemImage, style: iconStyle)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(DS.Typography.rowTitle(fontDesign))
                    .foregroundStyle(DS.Colors.textPrimary)
                    .lineLimit(1)

                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(DS.Typography.footnote(fontDesign))
                        .foregroundStyle(DS.Colors.textTertiary)
                        .lineLimit(2)
                }
            }

            Spacer(minLength: DS.Spacing.xs)

            trailingView
        }
        .padding(.vertical, 12)
        .padding(.horizontal, DS.Spacing.md)
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private var trailingView: some View {
        switch accessory {
        case .none:
            EmptyView()
        case .chevron:
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(DS.Colors.textTertiary)
        case .value(let text, let showChevron):
            HStack(spacing: 8) {
                Text(text)
                    .font(DS.Typography.subheadline(fontDesign))
                    .foregroundStyle(DS.Colors.textSecondary)
                    .lineLimit(1)

                if showChevron {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(DS.Colors.textTertiary)
                }
            }
        case .pill(let count):
            HStack(spacing: 8) {
                DSPill(text: count)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(DS.Colors.textTertiary)
            }
        }
    }
}
