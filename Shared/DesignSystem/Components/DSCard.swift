//
//  DSCard.swift
//  ChristInSong
//

import SwiftUI

struct DSCard<Content: View>: View {
    var padding: CGFloat
    var radius: CGFloat
    @ViewBuilder var content: Content

    init(
        padding: CGFloat = DS.Spacing.md,
        radius: CGFloat = DS.Radius.card,
        @ViewBuilder content: () -> Content
    ) {
        self.padding = padding
        self.radius = radius
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(DS.Colors.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(DS.Colors.cardBorder, lineWidth: 1)
            )
    }
}

struct DSCanvasBackgroundModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .background(DS.Colors.canvas.ignoresSafeArea())
    }
}

extension View {
    /// Applies AppScope's pure #000000 (Dark) / #F3F4F6 (Light) canvas and hides default list backgrounds.
    func dsCanvasBackground() -> some View {
        modifier(DSCanvasBackgroundModifier())
    }

    /// Styles any view as a 22pt continuous squircle DS card.
    func dsCardStyle(padding: CGFloat = DS.Spacing.md, radius: CGFloat = DS.Radius.card) -> some View {
        self
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(DS.Colors.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(DS.Colors.cardBorder, lineWidth: 1)
            )
    }
}
