//
//  HymnalsPickerUIView.swift
//  iOS
//
//  Created by Tinashe Mzondiwa on 2026-04-19.
//

import SwiftUI

struct HymnalsPickerUIView: View {
    @Environment(\.dsFontDesign) private var fontDesign

    let book: String
    let books: [StoreBook]
    let onSelect: (StoreBook) -> Void

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var isSheetPresented = false
    @State private var isFullScreenPresented = false
    @Namespace private var namespace

    var body: some View {
        Button {
            HapticsManager.instance.trigger(.light)

            if horizontalSizeClass == .compact {
                isFullScreenPresented = true
            } else {
                isSheetPresented = true
            }
        } label: {
            HStack(alignment: .center, spacing: 6) {
                Text(book)
                    .font(DS.Typography.subheadline(fontDesign, weight: .semibold))
                    .foregroundStyle(DS.Colors.textPrimary)
                    .lineLimit(1)

                Image(systemName: "chevron.compact.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(DS.Colors.textTertiary)
            }
        }
        .accessibilityIdentifier("hymnal_picker_button")
        .padding()
        .buttonStyle(.glass)
        .matchedTransitionSource(id: "transition-id", in: namespace)
        .sheet(isPresented: $isSheetPresented) {
            NavigationStack {
                HymnalsView(books: books) { book in
                    isSheetPresented = false
                    onSelect(book)
                } dismissAction: {
                    isSheetPresented = false
                }
            }
            .dsSheetBackground()
            #if os(iOS)
            .navigationTransition(.zoom(sourceID: "transition-id", in: namespace))
            #endif
        }
        #if os(iOS)
        .fullScreenCover(isPresented: $isFullScreenPresented) {
            NavigationStack {
                HymnalsView(books: books) { book in
                    isFullScreenPresented = false
                    onSelect(book)
                } dismissAction: {
                    isFullScreenPresented = false
                }
            }
            .dsSheetBackground()
            .navigationTransition(.zoom(sourceID: "transition-id", in: namespace))
        }
        #endif
    }
}

#Preview {
    HymnalsPickerUIView(
        book: "Christ In Song",
        books: [],
        onSelect: { _ in }
    )
}
