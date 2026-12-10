//
//  DSSelectionTile.swift
//  ChristInSong
//

import SwiftUI

struct DSSelectionTile<PreviewContent: View>: View {
    @Environment(\.dsFontDesign) private var fontDesign

    let title: LocalizedStringKey
    let isSelected: Bool
    let action: () -> Void
    @ViewBuilder let preview: PreviewContent

    init(
        title: LocalizedStringKey,
        isSelected: Bool,
        action: @escaping () -> Void,
        @ViewBuilder preview: () -> PreviewContent
    ) {
        self.title = title
        self.isSelected = isSelected
        self.action = action
        self.preview = preview()
    }

    var body: some View {
        Button {
            #if !os(tvOS)
            HapticsManager.instance.trigger(.toggleSwitch)
            #endif
            withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                action()
            }
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                preview
                    .frame(maxWidth: .infinity)
                    .frame(height: 76)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(DS.Colors.cardBorder, lineWidth: 1)
                    )

                HStack(spacing: 6) {
                    Text(title)
                        .font(DS.Typography.subheadline(fontDesign, weight: .semibold))
                        .foregroundStyle(DS.Colors.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    Spacer(minLength: 4)

                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(DS.Colors.textPrimary)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
            }
            .padding(10)
            .background(
                RoundedRectangle(cornerRadius: DS.Radius.tile, style: .continuous)
                    .fill(DS.Colors.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: DS.Radius.tile, style: .continuous)
                    .strokeBorder(
                        isSelected ? DS.Colors.accent : DS.Colors.cardBorder,
                        lineWidth: isSelected ? 2 : 1
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: DS.Radius.tile, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
