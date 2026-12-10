//
//  CollectionHymnsView.swift
//  iOS
//
//  Created by Tinashe  on 2021/02/25.
//

import SwiftUI

struct CollectionHymnsView: View {
    let collection: StoreCollection
    @EnvironmentObject var vm: CISAppViewModel
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        listContent
            .navigationTitle(collection.title)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if let hymns = collection.hymns, !hymns.isEmpty {
                    EditButton()
                }
            }
            #endif
    }

    private var listContent: some View {
        ZStack {
            DS.Colors.canvas
                .ignoresSafeArea()

            if let collectionHymns = collection.hymns, !collectionHymns.isEmpty {
                List {
                    Section {
                        ForEach(collectionHymns, id: \.id) { hymn in
                            NavigationLink {
                                HymnView(displayedHymn: hymn)
                            } label: {
                                HymnListRow(hymn: hymn)
                            }
                            .listRowBackground(DS.Colors.card)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 7, leading: 14, bottom: 7, trailing: 14))
                        }
                        .onDelete { indexSet in
                            for index in indexSet {
                                let id = collectionHymns[index].id
                                vm.removeHymn(with: id, fromCollectionId: collection.id)
                            }
                        }
                    }
                }
                #if os(iOS)
                .listStyle(.insetGrouped)
                #endif
                .padding(.horizontal, sizeClass == .regular ? 44 : 0)
                .dsCanvasBackground()
            } else {
                EmptyCollectionsView(caption: NSLocalizedString("Collection.Empty.Prompt", comment: "Empty prompt"))
            }
        }
    }
}
