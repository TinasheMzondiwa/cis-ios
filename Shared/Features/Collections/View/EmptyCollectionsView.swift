//
//  EmptyCollectionsView.swift
//  iOS
//
//  Created by Tinashe  on 2021/02/26.
//

import SwiftUI

struct EmptyCollectionsView: View {
    @Environment(\.dsFontDesign) private var fontDesign

    let caption: String

    var body: some View {
        VStack(spacing: DS.Spacing.md) {
            Image("EmptyCollections")
                .resizable()
                .scaledToFit()
                .frame(width: 120, height: 120)

            Text(caption)
                .font(DS.Typography.subheadline(fontDesign, weight: .medium))
                .multilineTextAlignment(.center)
                .foregroundStyle(DS.Colors.textSecondary)
                .padding(.bottom, 160)
        }
        .padding(DS.Spacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct EmptyCollectionsView_Previews: PreviewProvider {
    static var previews: some View {
        EmptyCollectionsView(caption: "Create a collection")
            .dsCanvasBackground()
            .preferredColorScheme(.dark)
    }
}
