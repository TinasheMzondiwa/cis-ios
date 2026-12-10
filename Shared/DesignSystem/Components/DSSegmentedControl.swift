//
//  DSSegmentedControl.swift
//  ChristInSong
//

import SwiftUI

struct DSSegmentedControl<Option: Identifiable & Equatable, LabelContent: View>: View {
    let options: [Option]
    @Binding var selection: Option
    @ViewBuilder let label: (Option, Bool) -> LabelContent

    @Namespace private var segmentNamespace

    var body: some View {
        HStack(spacing: 4) {
            ForEach(options) { option in
                let isSelected = (selection == option)

                Button {
                    #if !os(tvOS)
                    HapticsManager.instance.trigger(.toggleSwitch)
                    #endif
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                        selection = option
                    }
                } label: {
                    label(option, isSelected)
                        .foregroundStyle(isSelected ? DS.Colors.onAccent : DS.Colors.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .padding(.horizontal, 12)
                        .background {
                            if isSelected {
                                Capsule()
                                    .fill(DS.Colors.accent)
                                    .matchedGeometryEffect(id: "ds_active_segment", in: segmentNamespace)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(
            Capsule()
                .fill(DS.Colors.cardElevated)
        )
        .overlay(
            Capsule()
                .strokeBorder(DS.Colors.cardBorder, lineWidth: 1)
        )
    }
}
