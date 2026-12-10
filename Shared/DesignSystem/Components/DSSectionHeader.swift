//
//  DSSectionHeader.swift
//  ChristInSong
//

import SwiftUI

struct DSSectionHeader: View {
    enum Style {
        /// Uppercase tracked tertiary label (e.g., "DISPLAY & PRIVACY", "RECENT HYMNALS").
        case overline
        /// Bold rounded title3 heading with optional trailing count/detail (e.g., "All Hymnals  25").
        case prominent
    }

    @Environment(\.dsFontDesign) private var fontDesign

    let title: LocalizedStringKey
    var style: Style = .overline
    var trailing: String? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            switch style {
            case .overline:
                Text(title)
                    .font(DS.Typography.overline(fontDesign))
                    .tracking(0.8)
                    .textCase(.uppercase)
                    .foregroundStyle(DS.Colors.textTertiary)
            case .prominent:
                Text(title)
                    .font(DS.Typography.sectionTitle(fontDesign))
                    .foregroundStyle(DS.Colors.textPrimary)
            }

            Spacer(minLength: DS.Spacing.xs)

            if let trailing {
                Text(trailing)
                    .font(
                        style == .prominent
                            ? DS.Typography.subheadline(fontDesign, weight: .medium).monospacedDigit()
                            : DS.Typography.footnote(fontDesign, weight: .medium).monospacedDigit()
                    )
                    .foregroundStyle(DS.Colors.textTertiary)
            }
        }
        .padding(.horizontal, DS.Spacing.xxs)
    }
}

struct DSSectionFooter: View {
    @Environment(\.dsFontDesign) private var fontDesign

    let text: LocalizedStringKey
    var alignment: TextAlignment = .leading

    var body: some View {
        Text(text)
            .font(DS.Typography.footnote(fontDesign))
            .foregroundStyle(DS.Colors.textTertiary)
            .multilineTextAlignment(alignment)
            .lineSpacing(2)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: alignment == .center ? .center : .leading)
            .padding(.horizontal, 6)
    }
}
