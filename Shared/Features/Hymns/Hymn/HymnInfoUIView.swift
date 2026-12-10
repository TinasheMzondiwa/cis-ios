//
//  HymnInfoUIView.swift
//  ChristInSong
//
//  Created by Tinashe Mzondiwa on 2026-04-27.
//

import SwiftUI

struct HymnInfoUIView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dsFontDesign) private var fontDesign

    @AppStorage("hymnalFontSize") private var fontSize: Double = 22.0
    @AppStorage("hymnalTypeface") private var selectedFontRaw: String = AppTypeface.defaultTypeface.rawValue

    let title: String
    let hymnNumber: Int
    let titleEnglish: String?
    let hymnalReferences: String?
    let bookKey: String
    var bookTitle: String? = nil

    @EnvironmentObject private var tunePlayer: TunePlayer

    private var colors: HymnColors {
        HymnColors(scheme: colorScheme)
    }

    var body: some View {
        let typeface = AppTypeface(rawValue: selectedFontRaw) ?? .defaultTypeface

        VStack(alignment: .center, spacing: 10) {
            hymnPill(text: "#\(hymnNumber.formatted())")

            Text(title)
                .font(typeface.font(size: fontSize + 4, weight: .bold))
                .foregroundStyle(colors.onBackground)

            if let titleEnglish, !titleEnglish.isEmpty {
                Text(titleEnglish)
                    .font(typeface.font(size: fontSize - 2, weight: .medium))
                    .foregroundStyle(.secondary)
            }

            if let hymnalReferences, !hymnalReferences.isEmpty {
                hymnPill(text: hymnalReferences, systemImage: "book.closed")
                    .padding(.top, 2)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.bottom, 8)
        .padding(.horizontal, 16)
        .onAppear {
            tunePlayer.load(bookKey: bookKey, hymnNumber: hymnNumber, title: title, bookTitle: bookTitle)
        }
        .onChange(of: hymnNumber) { _, _ in
            tunePlayer.load(bookKey: bookKey, hymnNumber: hymnNumber, title: title, bookTitle: bookTitle)
        }
    }

    @ViewBuilder
    private func hymnPill(text: String, systemImage: String? = nil) -> some View {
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
        .foregroundStyle(colors.onSurfaceVariant)
        .background(
            Capsule()
                .fill(colors.surfaceVariant)
        )
    }
}

#Preview {
    VStack(spacing: 24) {
        HymnInfoUIView(
            title: "Letša Phalafala Moleti",
            hymnNumber: 1,
            titleEnglish: "Watchman, Blow The Gospel Trumpet",
            hymnalReferences: "AH 350 · CH 613",
            bookKey: "sdah"
        )
    }
    .padding()
    .background(HymnColors(scheme: .dark).background)
    .environmentObject(TunePlayer())
    .preferredColorScheme(.dark)
}
