//
//  PresentationThemeSheetView.swift
//  ChristInSong
//

import SwiftUI

struct PresentationThemeSheetView: View {
    @Environment(\.dsFontDesign) private var fontDesign
    @AppStorage("tv_background_theme") private var themeRaw: String = WorshipTheme.pine.rawValue

    private var currentTheme: WorshipTheme {
        WorshipTheme(rawValue: themeRaw) ?? .pine
    }

    private let sheetSurface = Color(red: 22 / 255, green: 21 / 255, blue: 26 / 255)
    private let cardWidth: CGFloat = 148

    var body: some View {
        VStack(alignment: .leading, spacing: DS.Spacing.md) {
            Text(LocalizedStringKey("Presentation.BackgroundTheme"))
                .font(DS.Typography.cardTitle(fontDesign))
                .foregroundStyle(Color.white)
                .padding(.horizontal, DS.Spacing.lg)
                .padding(.top, 8)

            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(WorshipTheme.allCases) { theme in
                            themeCard(for: theme)
                                .frame(width: cardWidth, alignment: .topLeading)
                                .id(theme.id)
                        }
                    }
                    .padding(.horizontal, DS.Spacing.lg)
                    .padding(.vertical, 2)
                }
                .onAppear {
                    proxy.scrollTo(currentTheme.id, anchor: .center)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.top, 22)
        .padding(.bottom, DS.Spacing.md)
        .preferredColorScheme(.dark)
        .presentationDetents([.height(305)])
        .presentationDragIndicator(.visible)
        .presentationBackground(sheetSurface)
    }

    @ViewBuilder
    private func themeCard(for theme: WorshipTheme) -> some View {
        let isSelected = (currentTheme == theme)

        Button {
            #if !os(tvOS)
            HapticsManager.instance.trigger(.toggleSwitch)
            #endif
            withAnimation(.easeInOut(duration: 0.3)) {
                themeRaw = theme.rawValue
            }
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                // Gradient Preview Box + 'Aa' + Checkmark
                ZStack {
                    WorshipThemePreview(theme: theme)

                    Text("Aa")
                        .font(AppTypeface.garamond.font(size: 24, weight: .bold))
                        .foregroundStyle(theme.chorusTextTint)

                    if isSelected {
                        VStack {
                            HStack {
                                Spacer()
                                ZStack {
                                    Circle()
                                        .fill(theme.accentTint)
                                        .frame(width: 19, height: 19)

                                    Image(systemName: "checkmark")
                                        .font(.system(size: 9.5, weight: .bold))
                                        .foregroundStyle(Color.black.opacity(0.85))
                                }
                                .padding(6)
                            }
                            Spacer()
                        }
                        .transition(.scale.combined(with: .opacity))
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 88)
                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.12), lineWidth: 0.8)
                )

                VStack(alignment: .leading, spacing: 4) {
                    Text(theme.title)
                        .font(DS.Typography.footnote(fontDesign, weight: .bold))
                        .foregroundStyle(Color.white)
                        .lineLimit(2)
                        .minimumScaleFactor(0.9)
                        .frame(minHeight: 32, alignment: .topLeading)

                    Text(theme.subtitle)
                        .font(.system(size: 11.5, weight: .regular, design: fontDesign))
                        .foregroundStyle(Color.white.opacity(0.60))
                        .lineLimit(2)
                        .frame(minHeight: 30, alignment: .topLeading)
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.white.opacity(isSelected ? 0.05 : 0.02))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(
                        isSelected ? theme.accentTint : Color.white.opacity(0.12),
                        lineWidth: isSelected ? 1.5 : 1
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    PresentationThemeSheetView()
}
