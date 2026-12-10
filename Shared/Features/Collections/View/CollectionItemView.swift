//
//  CollectionItemView.swift
//  iOS
//
//  Created by Tinashe  on 2021/02/25.
//

import SwiftUI

struct CollectionItemView: View {
    @Environment(\.dsFontDesign) private var fontDesign

    let item: StoreCollection

    var body: some View {
        HStack(spacing: 14) {
            DSIconBadge(systemName: "music.note.list", style: .tinted())

            VStack(alignment: .leading, spacing: 3) {
                Text(item.title)
                    .font(DS.Typography.rowTitle(fontDesign, weight: .semibold))
                    .foregroundStyle(DS.Colors.textPrimary)
                    .lineLimit(1)

                if let about = item.about, !about.isEmpty {
                    Text(about)
                        .font(DS.Typography.footnote(fontDesign))
                        .foregroundStyle(DS.Colors.textSecondary)
                        .lineLimit(2)
                }
            }

            Spacer(minLength: 8)

            DSPill(text: String(item.hymns?.count ?? 0), style: .tinted)
        }
        .padding(.vertical, 4)
    }
}
