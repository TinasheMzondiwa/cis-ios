//
//  VerseUIView.swift
//  iOS
//
//  Created by Tinashe Mzondiwa on 2026-04-12.
//

import SwiftUI

struct VerseUIView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dsFontDesign) private var fontDesign

    @AppStorage("hymnalFontSize") private var fontSize: Double = 22.0
    @AppStorage("hymnalTypeface") private var selectedFontRaw: String = AppTypeface.defaultTypeface.rawValue
    @AppStorage("hymnalTextAlignment") private var textAlignment: HymnalTextAlignment = .leading

    var colors: HymnColors {
        HymnColors(scheme: colorScheme)
    }

    let index: Int
    let lines: [String]

    @ViewBuilder
    private func indexBubble() -> some View {
        let bubbleSize = max(fontSize + 6, 26)
        Text("\(index)")
            .font(.system(size: max(fontSize - 6, 13), weight: .bold, design: fontDesign).monospacedDigit())
            .foregroundStyle(colors.onSurfaceVariant)
            .frame(width: bubbleSize, height: bubbleSize)
            .background(
                Circle()
                    .fill(colors.surfaceVariant)
            )
    }

    @ViewBuilder
    private func linesView(font: Font) -> some View {
        Text(lines.joined(separator: "\n"))
            .font(font)
            .foregroundStyle(colors.onBackground)
            .lineSpacing(6)
            .multilineTextAlignment(textAlignment.textAlignment)
            .textSelection(.enabled)
    }

    var body: some View {
        let typeface = AppTypeface(rawValue: selectedFontRaw) ?? .defaultTypeface
        let bodyFont = typeface.font(size: fontSize, weight: .regular)

        Group {
            if textAlignment == .center {
                VStack(alignment: .center, spacing: 12) {
                    indexBubble()
                    linesView(font: bodyFont)
                }
                .frame(maxWidth: .infinity, alignment: .center)
            } else {
                HStack(alignment: .top, spacing: 12) {
                    if textAlignment == .leading {
                        indexBubble()
                    }

                    linesView(font: bodyFont)
                        .frame(maxWidth: .infinity, alignment: textAlignment.frameAlignment)

                    if textAlignment == .trailing {
                        indexBubble()
                    }
                }
            }
        }
        .padding(.top, 12)
    }
}

#Preview {
    VerseUIView(
        index: 1,
        lines: [
            "On a hill far away",
            "Stood an old rugged cross",
            "The emblem of suffering and shame",
            "And I love that old cross",
            "Where the dearest and best",
            "For a world of lost sinners was slain",
        ]
    )
    .padding()
    .background(HymnColors(scheme: .dark).background)
    .preferredColorScheme(.dark)
}
