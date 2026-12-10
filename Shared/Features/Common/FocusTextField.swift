//
//  FocusTextField.swift
//  iOS
//
//  Created by Tinashe  on 2021/02/25.
//

import SwiftUI

struct FocusTextField: View {
    @Environment(\.dsFontDesign) private var fontDesign
    @FocusState private var isFocused: Bool
    @Binding var text: String

    var hint: String

    var body: some View {
        TextField(hint, text: $text)
            .focused($isFocused)
            .font(DS.Typography.body(fontDesign))
            .foregroundStyle(DS.Colors.textPrimary)
            .lineLimit(1)
            .padding(.horizontal, DS.Spacing.md)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: DS.Radius.control, style: .continuous)
                    .fill(DS.Colors.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: DS.Radius.control, style: .continuous)
                    .strokeBorder(
                        isFocused ? DS.Colors.accent : DS.Colors.cardBorder,
                        lineWidth: isFocused ? 1.5 : 1
                    )
            )
            .animation(.easeOut(duration: 0.18), value: isFocused)
    }
}

struct FocusTextField_Previews: PreviewProvider {
    static var previews: some View {
        FocusTextField(text: .constant(""), hint: "Title")
            .padding()
            .dsCanvasBackground()
            .preferredColorScheme(.dark)
    }
}
