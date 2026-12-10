//
//  DS+Tokens.swift
//  ChristInSong
//

import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

enum DS {
    // MARK: - Colors
    enum Colors {
        /// Dynamic color helper resolving seamlessly across Light and Dark appearances.
        static func dynamic(
            light: UInt,
            lightAlpha: Double = 1.0,
            dark: UInt,
            darkAlpha: Double = 1.0
        ) -> Color {
            #if canImport(UIKit)
            return Color(UIColor { traits in
                let isDark = traits.userInterfaceStyle == .dark
                let hex = isDark ? dark : light
                let alpha = isDark ? darkAlpha : lightAlpha
                return UIColor(
                    red: CGFloat((hex >> 16) & 0xFF) / 255.0,
                    green: CGFloat((hex >> 8) & 0xFF) / 255.0,
                    blue: CGFloat(hex & 0xFF) / 255.0,
                    alpha: CGFloat(alpha)
                )
            })
            #elseif canImport(AppKit)
            return Color(NSColor(name: nil) { appearance in
                let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
                let hex = isDark ? dark : light
                let alpha = isDark ? darkAlpha : lightAlpha
                return NSColor(
                    srgbRed: CGFloat((hex >> 16) & 0xFF) / 255.0,
                    green: CGFloat((hex >> 8) & 0xFF) / 255.0,
                    blue: CGFloat(hex & 0xFF) / 255.0,
                    alpha: CGFloat(alpha)
                )
            })
            #endif
        }

        /// Preserved Christ In Song brand accent color (#0B613A Light / #CD9B1D Dark).
        static let accent = Color.accentColor

        /// Foreground color over solid `accent` fills.
        static let onAccent = Color.white

        /// Soft 12–16% accent tint for AppScope-style inline pills, badges, and chorus highlights.
        static let accentSoft = dynamic(
            light: 0x0B613A,
            lightAlpha: 0.12,
            dark: 0xCD9B1D,
            darkAlpha: 0.16
        )

        /// Full-screen & sheet background canvas (Pure OLED #000000 in Dark, #F3F4F6 in Light).
        static let canvas = dynamic(light: 0xF3F4F6, dark: 0x000000)

        /// Primary card & grouped container surface (#121214 deep graphite in Dark, #FFFFFF in Light).
        static let card = dynamic(light: 0xFFFFFF, dark: 0x121214)

        /// Elevated surface for segmented tracks, circular toolbar buttons, keypad circles, and nested tiles.
        static let cardElevated = dynamic(light: 0xEAECEF, dark: 0x1B1C1E)

        /// Whisper-subtle hairline stroke around squircle cards.
        static let cardBorder = dynamic(
            light: 0x000000,
            lightAlpha: 0.05,
            dark: 0xFFFFFF,
            darkAlpha: 0.06
        )

        /// Primary text color (#0B0B0F Light / #FFFFFF Dark).
        static let textPrimary = dynamic(light: 0x0B0B0F, dark: 0xFFFFFF)

        /// Secondary text for subtitles, trailing row values, and body descriptions (#52525B Light / #A8A8AE Dark).
        static let textSecondary = dynamic(light: 0x52525B, dark: 0xA8A8AE)

        /// Tertiary text for uppercase overlines, section footers, counts, and chevrons (#86868E Light / #7A7A80 Dark).
        static let textTertiary = dynamic(light: 0x86868E, dark: 0x7A7A80)

        /// Semantic status colors
        static let success = dynamic(light: 0x16A34A, dark: 0x30D158)
        static let warning = dynamic(light: 0xD97706, dark: 0xFF9F0A)
        static let danger = dynamic(light: 0xDC2626, dark: 0xFF453A)
    }

    // MARK: - Spacing
    enum Spacing {
        static let xxs: CGFloat = 4
        static let xs: CGFloat = 8
        static let sm: CGFloat = 12
        static let md: CGFloat = 16
        /// Standard screen horizontal margin matching AppScope's 20pt inset.
        static let lg: CGFloat = 20
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 32
    }

    // MARK: - Corner Radii
    enum Radius {
        static let small: CGFloat = 10
        static let control: CGFloat = 14
        static let tile: CGFloat = 18
        /// Signature AppScope continuous squircle card radius.
        static let card: CGFloat = 22
    }

    // MARK: - Typography
    enum Typography {
        static func currentDesign() -> Font.Design {
            let raw = UserDefaults.standard.string(forKey: "appUIFontDesign") ?? DSUIFontPreference.rounded.rawValue
            return (DSUIFontPreference(rawValue: raw) ?? .rounded).fontDesign
        }

        static func screenTitle(_ design: Font.Design? = nil) -> Font {
            .system(.largeTitle, design: design ?? currentDesign(), weight: .bold)
        }

        static func sectionTitle(_ design: Font.Design? = nil) -> Font {
            .system(.title3, design: design ?? currentDesign(), weight: .bold)
        }

        static func overline(_ design: Font.Design? = nil) -> Font {
            .system(size: 11.5, weight: .semibold, design: design ?? currentDesign())
        }

        static func cardTitle(_ design: Font.Design? = nil) -> Font {
            .system(size: 17, weight: .semibold, design: design ?? currentDesign())
        }

        static func rowTitle(_ design: Font.Design? = nil, weight: Font.Weight = .medium) -> Font {
            .system(size: 16, weight: weight, design: design ?? currentDesign())
        }

        static func body(_ design: Font.Design? = nil) -> Font {
            .system(.body, design: design ?? currentDesign(), weight: .regular)
        }

        static func subheadline(_ design: Font.Design? = nil, weight: Font.Weight = .regular) -> Font {
            .system(.subheadline, design: design ?? currentDesign(), weight: weight)
        }

        static func footnote(_ design: Font.Design? = nil, weight: Font.Weight = .regular) -> Font {
            .system(.footnote, design: design ?? currentDesign(), weight: weight)
        }

        static func metric(_ design: Font.Design? = nil, size: CGFloat = 40) -> Font {
            .system(size: size, weight: .semibold, design: design ?? currentDesign()).monospacedDigit()
        }
    }
}

extension View {
    /// Applies `DS.Colors.canvas` directly to a sheet, popover, or fullScreenCover presentation container
    /// so iOS 26 does not show a mismatched translucent glass band behind the drag indicator or safe area.
    @ViewBuilder
    func dsSheetBackground() -> some View {
        #if os(tvOS)
        self
        #else
        self.presentationBackground(DS.Colors.canvas)
        #endif
    }
}
