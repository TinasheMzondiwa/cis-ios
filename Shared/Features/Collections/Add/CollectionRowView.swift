//
//  CollectionRowView.swift
//  iOS
//
//  Created by Tinashe  on 2021/02/25.
//

import SwiftUI

struct CollectionRowView: View {
    @Environment(\.dsFontDesign) private var fontDesign

    let item: StoreCollection
    let selected: Bool?

    var body: some View {
        HStack(spacing: 12) {
            CheckBoxView(checked: .constant(selected ?? false))

            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(DS.Typography.rowTitle(fontDesign, weight: .semibold))
                    .foregroundStyle(DS.Colors.textPrimary.opacity((selected ?? false) ? 1.0 : 0.85))

                if let about = item.about, !about.isEmpty {
                    Text(about)
                        .font(DS.Typography.footnote(fontDesign))
                        .foregroundStyle(DS.Colors.textSecondary)
                        .lineLimit(1)
                }
            }

            Spacer()
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }
}

struct CollectionRowView_Previews: PreviewProvider {
    static var previews: some View {
        VStack {
            CollectionRowView(item: .init(id: UUID(), title: "Favorite Hymns", dateCreated: .now), selected: true)
            CollectionRowView(item: .init(id: UUID(), title: "Sabbath Hymns", dateCreated: .now, about: "Hymns for family worship"), selected: false)
        }
        .padding()
        .dsCanvasBackground()
        .preferredColorScheme(.dark)
    }
}
