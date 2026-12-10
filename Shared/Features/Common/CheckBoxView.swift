//
//  CheckBoxView.swift
//  ChristInSong
//
//  Created by Tinashe  on 2021/02/27.
//

import SwiftUI

struct CheckBoxView: View {
    @Binding var checked: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(checked ? DS.Colors.accent : DS.Colors.cardElevated)
                .frame(width: 26, height: 26)
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(checked ? DS.Colors.accent : DS.Colors.cardBorder, lineWidth: 1.5)
                )

            if checked {
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(DS.Colors.onAccent)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.25, dampingFraction: 0.78), value: checked)
    }
}

struct CheckBoxView_Previews: PreviewProvider {
    static var previews: some View {
        HStack(spacing: 16) {
            CheckBoxView(checked: .constant(true))
            CheckBoxView(checked: .constant(false))
        }
        .padding()
        .dsCanvasBackground()
        .preferredColorScheme(.dark)
    }
}
