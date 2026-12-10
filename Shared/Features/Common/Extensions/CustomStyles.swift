//
//  CustomStyles.swift
//  iOS
//
//  Created by Tinashe  on 2021/03/07.
//

import Foundation
import SwiftUI

extension View {
    func navButtonStyle() -> some View {
        self.modifier(SfSymbolModifier())
    }
}

struct SfSymbolModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .imageScale(.small)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(DS.Colors.textPrimary)
            .padding(.all, 10)
    }
}
