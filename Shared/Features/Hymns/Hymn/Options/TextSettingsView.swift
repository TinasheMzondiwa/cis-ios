//
//  TextSettingsView.swift
//  iOS
//
//  Created by Tinashe Mzondiwa on 2026-04-19.
//

import SwiftUI

struct TextSettingsView: View {
    @Environment(\.dsFontDesign) private var fontDesign

    @AppStorage("hymnalFontSize") private var fontSize: Double = 22.0
    @AppStorage("hymnalTypeface") private var selectedFontRaw: String = AppTypeface.defaultTypeface.rawValue
    @AppStorage("hymnalTextAlignment") private var textAlignment: HymnalTextAlignment = .leading

    var body: some View {
        let typeface = AppTypeface(rawValue: selectedFontRaw) ?? .defaultTypeface

        VStack(alignment: .leading, spacing: DS.Spacing.lg) {
            // TYPEFACE
            VStack(alignment: .leading, spacing: DS.Spacing.xs) {
                DSSectionHeader(title: "Typeface", style: .overline)

                Menu {
                    Picker(LocalizedStringKey("Text.Selection"), selection: $selectedFontRaw) {
                        ForEach(AppTypeface.allCases, id: \.rawValue) { type in
                            Text(type.rawValue)
                                .font(type.font(size: 18))
                                .tag(type.rawValue)
                        }
                    }
                } label: {
                    DSCard(padding: DS.Spacing.md, radius: DS.Radius.tile) {
                        HStack {
                            Text(selectedFontRaw)
                                .font(typeface.font(size: 19, weight: .semibold))
                                .foregroundStyle(DS.Colors.textPrimary)

                            Spacer()

                            Image(systemName: "chevron.up.chevron.down")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(DS.Colors.textTertiary)
                        }
                    }
                }
                .buttonStyle(.plain)
            }

            // TEXT SIZE
            VStack(alignment: .leading, spacing: DS.Spacing.xs) {
                DSSectionHeader(
                    title: "Text Size",
                    style: .overline,
                    trailing: "\(Int(fontSize)) pt"
                )

                DSCard(padding: DS.Spacing.md, radius: DS.Radius.tile) {
                    HStack(spacing: DS.Spacing.sm) {
                        SFSymbol.testFormatSmaller
                            .foregroundStyle(DS.Colors.textSecondary)

                        Slider(value: $fontSize, in: 12...40)
                            .tint(DS.Colors.accent)

                        SFSymbol.testFormatLarger
                            .foregroundStyle(DS.Colors.textPrimary)
                    }
                }
            }

            // ALIGNMENT
            VStack(alignment: .leading, spacing: DS.Spacing.xs) {
                DSSectionHeader(title: "Alignment", style: .overline)

                DSSegmentedControl(options: HymnalTextAlignment.allCases, selection: $textAlignment) { option, isSelected in
                    Image(systemName: option.icon)
                        .font(.system(size: 15, weight: isSelected ? .bold : .medium))
                }
            }
        }
        .padding(.horizontal, DS.Spacing.lg)
        .padding(.top, 28)
        .padding(.bottom, DS.Spacing.lg)
        .presentationDragIndicator(.visible)
        .dsSheetBackground()
    }
}

#Preview {
    TextSettingsView()
        .preferredColorScheme(.dark)
}
