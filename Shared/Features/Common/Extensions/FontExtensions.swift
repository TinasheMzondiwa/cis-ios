//
//  FontExtensions.swift
//  ChristInSong
//
//  Created by Tinashe  on 2021/03/03.
//

import Foundation
import SwiftUI

extension View {
    func headLineStyle(selected: Bool = true) -> some View {
        self.modifier(FontModifier(style: .headline, weight: .semibold))
            .foregroundStyle(DS.Colors.textPrimary.opacity(selected ? 1.0 : 0.72))
    }

    func subHeadLineStyle() -> some View {
        self.modifier(FontModifier(style: .subheadline))
            .foregroundStyle(DS.Colors.textSecondary)
    }

    func footNoteStyle() -> some View {
        self.modifier(FontModifier(style: .footnote))
            .foregroundStyle(DS.Colors.textTertiary)
    }

    func bodyStyle() -> some View {
        self.modifier(FontModifier(style: .body))
            .foregroundStyle(DS.Colors.textPrimary)
    }

    func titleStyle() -> some View {
        self.modifier(FontModifier(style: .title, weight: .bold))
            .foregroundStyle(DS.Colors.textPrimary)
    }

    func title2Style() -> some View {
        self.modifier(FontModifier(style: .title2, weight: .bold))
            .foregroundStyle(DS.Colors.textPrimary)
    }
}

struct FontModifier: ViewModifier {
    @Environment(\.dsFontDesign) private var fontDesign
    let style: Font.TextStyle
    var weight: Font.Weight? = nil

    func body(content: Content) -> some View {
        if let weight {
            content
                .font(.system(style, design: fontDesign, weight: weight))
        } else {
            content
                .font(.system(style, design: fontDesign))
        }
    }
}
