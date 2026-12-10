//
//  DSButtons.swift
//  ChristInSong
//

import SwiftUI

struct DSIconButton: View {
    let systemName: String
    var isActive: Bool = false
    let action: () -> Void

    var body: some View {
        Button {
            #if !os(tvOS)
            HapticsManager.instance.trigger(.light)
            #endif
            action()
        } label: {
            Image(systemName: systemName)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(isActive ? DS.Colors.accent : DS.Colors.textPrimary)
                .frame(width: 36, height: 36)
                .background(
                    Circle()
                        .fill(isActive ? DS.Colors.accentSoft : DS.Colors.cardElevated)
                )
                .overlay(
                    Circle()
                        .strokeBorder(DS.Colors.cardBorder, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

struct DSPrimaryButton: View {
    @Environment(\.dsFontDesign) private var fontDesign

    let title: LocalizedStringKey
    let action: () -> Void

    var body: some View {
        Button {
            #if !os(tvOS)
            HapticsManager.instance.trigger(.buttonPress)
            #endif
            action()
        } label: {
            Text(title)
                .font(DS.Typography.cardTitle(fontDesign))
                .foregroundStyle(DS.Colors.onAccent)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .padding(.horizontal, DS.Spacing.lg)
                .background(
                    Capsule()
                        .fill(DS.Colors.accent)
                )
        }
        .buttonStyle(DSPressableButtonStyle())
    }
}

struct DSPressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}
