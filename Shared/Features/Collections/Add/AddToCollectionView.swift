//
//  AddToCollectionView.swift
//  iOS
//
//  Created by Tinashe  on 2021/02/25.
//

import SwiftUI

struct AddToCollectionView: View {
    @EnvironmentObject var vm: CISAppViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dsFontDesign) private var fontDesign

    let hymn: StoreHymn
    var onHymnAdded: (() -> Void)? = nil

    @State private var state: ViewState = .add

    @State private var collectionTitle: String = ""
    @State private var collectionAbout: String = ""

    private func leadingButtonAction() {
        switch state {
        case .add:
            if vm.collectionsSheetShown {
                vm.toggleCollectionSheetVisibility()
            } else {
                dismiss()
            }
        case .create:
            state = .add
        }
    }

    private func clearForm() {
        collectionTitle = ""
        collectionAbout = ""
        state = .add
    }

    private func trailingButtonAction() {
        switch state {
        case .add:
            state = .create
        case .create:
            if !collectionTitle.trimmingCharacters(in: .whitespaces).isEmpty {
                vm.addCollection(with: collectionTitle, and: collectionAbout)
                clearForm()
            }
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                DS.Colors.canvas
                    .ignoresSafeArea()

                switch state {
                case .create: createContent
                case .add: addContent
                }
            }
            .navigationTitle(Text(state.title))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        HapticsManager.instance.trigger(.buttonPress)
                        withAnimation {
                            leadingButtonAction()
                        }
                    } label: {
                        state.navigation
                            .navButtonStyle()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        HapticsManager.instance.trigger(.buttonPress)
                        withAnimation {
                            trailingButtonAction()
                        }
                    } label: {
                        Label(
                            title: {
                                Text(state.actionTitle)
                                    .font(DS.Typography.subheadline(fontDesign, weight: .semibold))
                            },
                            icon: { state.actionIcon }
                        )
                    }
                }
            }
        }
        .presentationDragIndicator(.visible)
        .dsSheetBackground()
    }

    private var addContent: some View {
        VStack {
            if vm.allCollections.isEmpty {
                EmptyCollectionsView(caption: NSLocalizedString("Collections.Empty.Prompt", comment: "Empty state"))
            } else {
                List {
                    Section {
                        ForEach(vm.allCollections, id: \.id) { collection in
                            let added = collection.hymns?.contains { $0.id == hymn.id }
                            Button {
                                if added == true {
                                    HapticsManager.instance.trigger(.success)
                                } else {
                                    HapticsManager.instance.trigger(.light)
                                    onHymnAdded?()
                                }

                                withAnimation {
                                    vm.toggle(hymn: hymn, collection: collection)
                                }
                            } label: {
                                CollectionRowView(item: collection, selected: added)
                            }
                            .buttonStyle(.plain)
                            .listRowBackground(DS.Colors.card)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 6, leading: 14, bottom: 6, trailing: 14))
                        }
                    }
                }
                #if os(iOS)
                .listStyle(.insetGrouped)
                #endif
                .dsCanvasBackground()
                .transition(.moveAndFade)
            }
        }
    }

    private var createContent: some View {
        VStack(alignment: .leading, spacing: DS.Spacing.md) {
            VStack(alignment: .leading, spacing: DS.Spacing.sm) {
                FocusTextField(text: $collectionTitle, hint: NSLocalizedString("Common.Title", comment: "hint"))
                FocusTextField(text: $collectionAbout, hint: NSLocalizedString("Collection.Description", comment: "hint"))
            }
            .padding(.horizontal, DS.Spacing.lg)
            .padding(.top, DS.Spacing.md)

            Spacer()
        }
        .dsCanvasBackground()
        .resignKeyboardOnDragGesture()
        .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .trailing)))
    }
}

extension AnyTransition {
    static var moveAndFade: AnyTransition {
        let insertion = AnyTransition.move(edge: .leading)
            .combined(with: .opacity)
        let removal = AnyTransition.move(edge: .leading)
            .combined(with: .opacity)
        return .asymmetric(insertion: insertion, removal: removal)
    }
}
