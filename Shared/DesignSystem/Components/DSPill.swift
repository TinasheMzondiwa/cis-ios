//
//  DSPill.swift
//  ChristInSong
//

import SwiftUI

struct DSPill: View {
    enum Style {
        /// Soft 12–16% accent tint with full-saturation accent foreground (AppScope metric pills).
        case tinted
        /// Solid brand accent fill with white foreground (AppScope Summary header pill & active chips).
        case filled
        /// Neutral elevated surface pill with hairline border (counts, cross-references).
        case neutral
    }

    @Environment(\.dsFontDesign) private var fontDesign

    let text: String
    var systemImage: String? = nil
    var style: Style = .tinted

    var body: some View {
        HStack(spacing: 5) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 11, weight: .bold))
            }

            Text(text)
                .font(DS.Typography.footnote(fontDesign, weight: .semibold).monospacedDigit())
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .foregroundStyle(foregroundColor)
        .background(
            Capsule()
                .fill(backgroundColor)
        )
        .overlay(
            Capsule()
                .strokeBorder(style == .neutral ? DS.Colors.cardBorder : .clear, lineWidth: 1)
        )
    }

    private var foregroundColor: Color {
        switch style {
        case .tinted:
            return DS.Colors.accent
        case .filled:
            return DS.Colors.onAccent
        case .neutral:
            return DS.Colors.textSecondary
        }
    }

    private var backgroundColor: Color {
        switch style {
        case .tinted:
            return DS.Colors.accentSoft
        case .filled:
            return DS.Colors.accent
        case .neutral:
            return DS.Colors.cardElevated
        }
    }
}
