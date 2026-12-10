//
//  WorshipTheme.swift
//  ChristInSong
//

import SwiftUI

enum WorshipTheme: String, CaseIterable, Identifiable {
    case pine = "pine"
    case slate = "slate"
    case black = "black"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pine:
            return NSLocalizedString("Settings.Theme.Pine.Title", comment: "")
        case .slate:
            return NSLocalizedString("Settings.Theme.Slate.Title", comment: "")
        case .black:
            return NSLocalizedString("Settings.Theme.Black.Title", comment: "")
        }
    }

    var subtitle: String {
        switch self {
        case .pine:
            return NSLocalizedString("Settings.Theme.Pine.Desc", comment: "")
        case .slate:
            return NSLocalizedString("Settings.Theme.Slate.Desc", comment: "")
        case .black:
            return NSLocalizedString("Settings.Theme.Black.Desc", comment: "")
        }
    }

    /// Accent tint for stanza numbers, uppercase CHORUS label, active slide dot, and selected theme border.
    var accentTint: Color {
        switch self {
        case .pine:
            return Color(red: 223 / 255, green: 197 / 255, blue: 116 / 255) // #DFC574 Warm Antique Gold
        case .slate:
            return Color(red: 158 / 255, green: 200 / 255, blue: 232 / 255) // #9EC8E8 Soft Sky Ice
        case .black:
            return Color(red: 223 / 255, green: 197 / 255, blue: 116 / 255)
        }
    }

    /// Tinted serif color for italic Chorus lyrics and theme preview 'Aa' glyph.
    var chorusTextTint: Color {
        switch self {
        case .pine:
            return Color(red: 244 / 255, green: 234 / 255, blue: 194 / 255) // #F4EAC2 Warm Champagne
        case .slate:
            return Color(red: 214 / 255, green: 238 / 255, blue: 255 / 255) // #D6EEFF Pale Ice Azure
        case .black:
            return Color(white: 0.96)
        }
    }
}

// MARK: - Ambient Apple-Style Fluid Mesh Background
struct AmbientWorshipBackground: View {
    @AppStorage("tv_background_theme") private var themeRaw: String = WorshipTheme.pine.rawValue
    @State private var animate = false

    private var currentTheme: WorshipTheme {
        WorshipTheme(rawValue: themeRaw) ?? .pine
    }

    var body: some View {
        ZStack {
            switch currentTheme {
            case .slate:
                slateMesh
            case .pine:
                pineMesh
            case .black:
                Color.black.ignoresSafeArea()
            }
        }
        .animation(.easeInOut(duration: 0.6), value: themeRaw)
        .onAppear {
            withAnimation(.easeInOut(duration: 10).repeatForever(autoreverses: true)) {
                animate = true
            }
        }
    }

    @ViewBuilder
    private var slateMesh: some View {
        ZStack {
            Color(red: 6 / 255, green: 9 / 255, blue: 17 / 255)
                .ignoresSafeArea()

            GeometryReader { proxy in
                let w = proxy.size.width
                let h = proxy.size.height

                ZStack {
                    // 1. Top-Left: Muted Dusky Rose
                    Circle()
                        .fill(Color(red: 135 / 255, green: 65 / 255, blue: 82 / 255).opacity(0.28))
                        .frame(width: w * 0.58, height: w * 0.58)
                        .position(x: animate ? w * 0.22 : w * 0.17, y: animate ? h * 0.24 : h * 0.18)
                        .blur(radius: 110)

                    // 2. Top-Center: Muted Slate Azure
                    Ellipse()
                        .fill(Color(red: 20 / 255, green: 82 / 255, blue: 145 / 255).opacity(0.38))
                        .frame(width: w * 0.68, height: h * 0.72)
                        .position(x: animate ? w * 0.53 : w * 0.47, y: animate ? h * 0.28 : h * 0.33)
                        .blur(radius: 120)

                    // 3. Top-Right: Pale Slate Sky
                    Circle()
                        .fill(Color(red: 90 / 255, green: 125 / 255, blue: 160 / 255).opacity(0.20))
                        .frame(width: w * 0.52, height: w * 0.52)
                        .position(x: animate ? w * 0.83 : w * 0.77, y: animate ? h * 0.19 : h * 0.25)
                        .blur(radius: 110)

                    // 4. Center-Lower: Deep Muted Cerulean
                    Ellipse()
                        .fill(Color(red: 22 / 255, green: 70 / 255, blue: 125 / 255).opacity(0.32))
                        .frame(width: w * 0.78, height: h * 0.62)
                        .position(x: animate ? w * 0.47 : w * 0.53, y: animate ? h * 0.68 : h * 0.62)
                        .blur(radius: 130)
                }
                .drawingGroup()
            }
            .ignoresSafeArea()

            LinearGradient(
                stops: [
                    .init(color: Color.black.opacity(0.35), location: 0.0),
                    .init(color: Color.clear, location: 0.32),
                    .init(color: Color.black.opacity(0.60), location: 0.75),
                    .init(color: Color.black.opacity(0.88), location: 1.0)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
        }
    }

    @ViewBuilder
    private var pineMesh: some View {
        ZStack {
            Color(red: 4 / 255, green: 9 / 255, blue: 6 / 255)
                .ignoresSafeArea()

            GeometryReader { proxy in
                let w = proxy.size.width
                let h = proxy.size.height

                ZStack {
                    // 1. Top-Left: Antique Bronze
                    Circle()
                        .fill(Color(red: 155 / 255, green: 115 / 255, blue: 32 / 255).opacity(0.26))
                        .frame(width: w * 0.58, height: w * 0.58)
                        .position(x: animate ? w * 0.22 : w * 0.17, y: animate ? h * 0.24 : h * 0.18)
                        .blur(radius: 110)

                    // 2. Top-Center: Deep Pine
                    Ellipse()
                        .fill(Color(red: 16 / 255, green: 52 / 255, blue: 30 / 255).opacity(0.48))
                        .frame(width: w * 0.68, height: h * 0.72)
                        .position(x: animate ? w * 0.53 : w * 0.47, y: animate ? h * 0.28 : h * 0.33)
                        .blur(radius: 120)

                    // 3. Top-Right: Warm Gold Tint
                    Circle()
                        .fill(Color(red: 135 / 255, green: 105 / 255, blue: 40 / 255).opacity(0.18))
                        .frame(width: w * 0.52, height: w * 0.52)
                        .position(x: animate ? w * 0.83 : w * 0.77, y: animate ? h * 0.19 : h * 0.25)
                        .blur(radius: 110)

                    // 4. Center-Lower: Rich Spruce
                    Ellipse()
                        .fill(Color(red: 10 / 255, green: 38 / 255, blue: 22 / 255).opacity(0.40))
                        .frame(width: w * 0.78, height: h * 0.62)
                        .position(x: animate ? w * 0.47 : w * 0.53, y: animate ? h * 0.68 : h * 0.62)
                        .blur(radius: 130)
                }
                .drawingGroup()
            }
            .ignoresSafeArea()

            LinearGradient(
                stops: [
                    .init(color: Color.black.opacity(0.38), location: 0.0),
                    .init(color: Color.clear, location: 0.30),
                    .init(color: Color.black.opacity(0.65), location: 0.75),
                    .init(color: Color.black.opacity(0.90), location: 1.0)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
        }
    }
}

// MARK: - Compact Theme Thumbnail Preview
struct WorshipThemePreview: View {
    let theme: WorshipTheme

    var body: some View {
        switch theme {
        case .pine:
            Color(red: 4 / 255, green: 9 / 255, blue: 6 / 255)
                .overlay {
                    ZStack {
                        Circle()
                            .fill(Color(red: 155 / 255, green: 115 / 255, blue: 32 / 255).opacity(0.55))
                            .frame(width: 80, height: 80)
                            .offset(x: -40, y: -24)
                            .blur(radius: 22)

                        Ellipse()
                            .fill(Color(red: 16 / 255, green: 52 / 255, blue: 30 / 255).opacity(0.80))
                            .frame(width: 110, height: 84)
                            .offset(x: 12, y: 10)
                            .blur(radius: 22)

                        Circle()
                            .fill(Color(red: 135 / 255, green: 105 / 255, blue: 40 / 255).opacity(0.35))
                            .frame(width: 65, height: 65)
                            .offset(x: 44, y: -20)
                            .blur(radius: 18)
                    }
                }
        case .slate:
            Color(red: 6 / 255, green: 9 / 255, blue: 17 / 255)
                .overlay {
                    ZStack {
                        Circle()
                            .fill(Color(red: 135 / 255, green: 65 / 255, blue: 82 / 255).opacity(0.55))
                            .frame(width: 80, height: 80)
                            .offset(x: -40, y: -24)
                            .blur(radius: 22)

                        Ellipse()
                            .fill(Color(red: 20 / 255, green: 82 / 255, blue: 145 / 255).opacity(0.75))
                            .frame(width: 110, height: 84)
                            .offset(x: 12, y: 8)
                            .blur(radius: 22)

                        Circle()
                            .fill(Color(red: 90 / 255, green: 125 / 255, blue: 160 / 255).opacity(0.40))
                            .frame(width: 65, height: 65)
                            .offset(x: 44, y: -20)
                            .blur(radius: 18)
                    }
                }
        case .black:
            Color.black
                .overlay {
                    LinearGradient(
                        colors: [Color.white.opacity(0.05), Color.clear],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
        }
    }
}

extension View {
    func tvAmbientBackground() -> some View {
        self.background(AmbientWorshipBackground())
    }
}
