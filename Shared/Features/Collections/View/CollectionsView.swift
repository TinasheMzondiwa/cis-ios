//
//  CollectionsView.swift
//  ChristInSong
//
//  Created by Tinashe  on 2020/07/14.
//

import SwiftUI

struct CollectionsView: View {
    @State private var filterQuery: String = ""

    @EnvironmentObject var vm: CISAppViewModel
    @Environment(\.horizontalSizeClass) private var sizeClass

    private var filteredCollections: [StoreCollection] {
        if filterQuery.trimmed.isEmpty {
            return vm.allCollections
        } else {
            return vm.allCollections.filter {
                $0.title.localizedCaseInsensitiveContains(filterQuery) ||
                ($0.about ?? "").localizedCaseInsensitiveContains(filterQuery)
            }
        }
    }

    var body: some View {
        #if os(iOS)
        NavigationStack {
            content
                .navigationTitle(LocalizedStringKey("Collections"))
                .toolbar {
                    if !filteredCollections.isEmpty {
                        EditButton()
                    }
                }
        }
        #else
        content
            .frame(minWidth: 300, idealWidth: 500)
        #endif
    }

    var content: some View {
        ZStack {
            DS.Colors.canvas
                .ignoresSafeArea()

            if filteredCollections.isEmpty && filterQuery.isEmpty {
                EmptyCollectionsView(caption: NSLocalizedString("Collections.Organise.Prompt", comment: "Empty prompt"))
            } else {
                List {
                    Section {
                        ForEach(filteredCollections, id: \.id) { collection in
                            NavigationLink {
                                CollectionHymnsView(collection: collection)
                            } label: {
                                CollectionItemView(item: collection)
                            }
                            .listRowBackground(DS.Colors.card)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 8, leading: 14, bottom: 8, trailing: 14))
                        }
                        .onDelete { indexSet in
                            for index in indexSet {
                                let id = filteredCollections[index].id
                                vm.removeCollection(with: id)
                            }
                        }
                    }
                }
                #if os(iOS)
                .listStyle(.insetGrouped)
                #endif
                .padding(.horizontal, sizeClass == .regular ? 44 : 0)
                .dsCanvasBackground()
                .searchable(text: $filterQuery)
                .onChange(of: filterQuery) { _, newValue in
                    filterQuery = newValue
                }
                .resignKeyboardOnDragGesture()
            }
        }
        .task {
            AnalyticsManager.shared.logScreen(name: "CollectionsView")
        }
    }
}

struct CollectionsView_Previews: PreviewProvider {
    static var previews: some View {
        CollectionsView()
            .environmentObject(CISAppViewModel.sample)
            .preferredColorScheme(.dark)
    }
}
