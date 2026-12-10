//
//  AppearanceSheetView.swift
//  ChristInSong
//

import SwiftUI

struct AppearanceSheetView: View {
    private enum AppearanceTab: String, CaseIterable, Identifiable {
        case theme
        case font

        var id: String { rawValue }

        var titleKey: LocalizedStringKey {
            switch self {
            case .theme: return "Appearance.Tab.Theme"
            case .font: return "Appearance.Tab.Font"
            }
        }
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dsFontDesign) private var fontDesign

    @AppStorage("appThemePreference") private var themeRaw: String = DSThemePreference.system.rawValue
    @AppStorage("appUIFontDesign") private var fontRaw: String = DSUIFontPreference.rounded.rawValue

    @State private var selectedTab: AppearanceTab = .theme

    private var selectedTheme: DSThemePreference {
        DSThemePreference(rawValue: themeRaw) ?? .system
    }

    private var selectedFont: DSUIFontPreference {
        DSUIFontPreference(rawValue: fontRaw) ?? .rounded
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Spacing.lg) {
            // Sheet Header
            ZStack {
                HStack {
                    DSIconButton(systemName: "xmark") {
                        dismiss()
                    }
                    Spacer()
                }

                Text(LocalizedStringKey("Appearance.Title"))
                    .font(DS.Typography.cardTitle(fontDesign))
                    .foregroundStyle(DS.Colors.textPrimary)
            }

            // Segmented Tab Bar (Theme | Font)
            DSSegmentedControl(options: AppearanceTab.allCases, selection: $selectedTab) { tab, isSelected in
                Text(tab.titleKey)
                    .font(DS.Typography.subheadline(fontDesign, weight: isSelected ? .semibold : .medium))
            }

            // Content Area
            Group {
                switch selectedTab {
                case .theme:
                    themeSection
                case .font:
                    fontSection
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, DS.Spacing.lg)
        .padding(.top, 24)
        .padding(.bottom, DS.Spacing.md)
        .presentationDetents([.height(360)])
        .presentationDragIndicator(.visible)
        .dsSheetBackground()
    }

    // MARK: - Theme Selection Tiles
    private var themeSection: some View {
        VStack(alignment: .leading, spacing: DS.Spacing.sm) {
            HStack(spacing: 10) {
                ForEach(DSThemePreference.allCases) { option in
                    DSSelectionTile(
                        title: option.localizedTitleKey,
                        isSelected: selectedTheme == option,
                        action: {
                            themeRaw = option.rawValue
                        }
                    ) {
                        ThemeMiniPreview(mode: option)
                    }
                }
            }

            DSSectionFooter(text: "Appearance.Theme.Footer")
        }
    }

    // MARK: - Font Selection Tiles
    private var fontSection: some View {
        VStack(alignment: .leading, spacing: DS.Spacing.sm) {
            HStack(spacing: 12) {
                ForEach(DSUIFontPreference.allCases) { option in
                    DSSelectionTile(
                        title: LocalizedStringKey(
                            option == .rounded ? "Appearance.Font.Rounded" : "Appearance.Font.Standard"
                        ),
                        isSelected: selectedFont == option,
                        action: {
                            fontRaw = option.rawValue
                        }
                    ) {
                        ZStack {
                            DS.Colors.canvas

                            HStack(alignment: .firstTextBaseline, spacing: 6) {
                                Text("Aa")
                                    .font(.system(size: 26, weight: .bold, design: option.fontDesign))
                                    .foregroundStyle(DS.Colors.textPrimary)

                                Text("123")
                                    .font(.system(size: 16, weight: .medium, design: option.fontDesign).monospacedDigit())
                                    .foregroundStyle(DS.Colors.textSecondary)
                            }
                        }
                    }
                }
            }

            DSSectionFooter(text: "Appearance.Font.Footer")
        }
    }
}

private struct ThemeMiniPreview: View {
    let mode: DSThemePreference

    var body: some View {
        switch mode {
        case .light:
            miniCard(
                canvas: Color(hex: 0xF3F4F6),
                surface: .white,
                primaryBar: Color(hex: 0x0B0B0F),
                secondaryBar: Color(hex: 0x86868E).opacity(0.45),
                border: Color.black.opacity(0.08)
            )
        case .dark:
            miniCard(
                canvas: .black,
                surface: Color(hex: 0x141416),
                primaryBar: .white,
                secondaryBar: Color.white.opacity(0.28),
                border: Color.white.opacity(0.10)
            )
        case .system:
            GeometryReader { geo in
                ZStack {
                    miniCard(
                        canvas: .black,
                        surface: Color(hex: 0x141416),
                        primaryBar: .white,
                        secondaryBar: Color.white.opacity(0.28),
                        border: Color.white.opacity(0.10)
                    )

                    miniCard(
                        canvas: Color(hex: 0xF3F4F6),
                        surface: .white,
                        primaryBar: Color(hex: 0x0B0B0F),
                        secondaryBar: Color(hex: 0x86868E).opacity(0.45),
                        border: Color.black.opacity(0.08)
                    )
                    .mask(alignment: .leading) {
                        Rectangle()
                            .frame(width: geo.size.width / 2)
                    }
                }
            }
        }
    }

    private func miniCard(
        canvas: Color,
        surface: Color,
        primaryBar: Color,
        secondaryBar: Color,
        border: Color
    ) -> some View {
        ZStack {
            canvas

            VStack(alignment: .leading, spacing: 6) {
                Capsule()
                    .fill(primaryBar)
                    .frame(width: 28, height: 6)

                Capsule()
                    .fill(secondaryBar)
                    .frame(width: 44, height: 3.5)

                Spacer(minLength: 4)

                Capsule()
                    .fill(secondaryBar)
                    .frame(width: 20, height: 3.5)
            }
            .padding(10)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(border, lineWidth: 0.8)
            )
            .padding(8)
        }
    }
}

#Preview {
    AppearanceSheetView()
        .preferredColorScheme(.dark)
}
