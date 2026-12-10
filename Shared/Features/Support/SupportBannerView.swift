//
//  SupportBannerView.swift
//  ChristInSong
//
//  Created by Tinashe Mzondiwa on 2026-06-04.
//

import SwiftUI

struct SupportBannerView: View {
    @Environment(\.dsFontDesign) private var fontDesign

    let action: () -> Void

    private let preciseMessageKeys = [
        "Support.Banner.1",
        "Support.Banner.2",
        "Support.Banner.3",
        "Support.Banner.4"
    ]

    private var timedMessageKey: LocalizedStringKey {
        let dayOfYear = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 0
        let index = dayOfYear % preciseMessageKeys.count
        return LocalizedStringKey(preciseMessageKeys[index])
    }

    var body: some View {
        Button(action: action) {
            DSCard(padding: DS.Spacing.md) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        DSPill(
                            text: NSLocalizedString("Support", value: "Support", comment: ""),
                            systemImage: "heart.fill",
                            style: .tinted
                        )

                        Spacer()

                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(DS.Colors.textTertiary)
                    }

                    Text(timedMessageKey)
                        .font(DS.Typography.subheadline(fontDesign, weight: .medium))
                        .foregroundStyle(DS.Colors.textPrimary)
                        .multilineTextAlignment(.leading)
                        .lineSpacing(2)
                }
            }
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    SupportBannerView(action: {})
        .padding()
        .dsCanvasBackground()
        .preferredColorScheme(.dark)
}
