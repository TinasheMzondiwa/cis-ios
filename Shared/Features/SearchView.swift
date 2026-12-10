//
//  SearchView.swift
//  iOS
//
//  Created by Tinashe Mzondiwa on 2026-05-17.
//

import SwiftUI

struct SearchView: View {
    @EnvironmentObject var vm: CISAppViewModel
    @Environment(\.dsFontDesign) private var fontDesign
    @State private var filterQuery: String = ""
    @State private var searchTask: Task<Void, Never>? = nil

    @State private var allMatches: [StoreBook: [StoreHymn]] = [:]
    @State private var selectedBookKey: String? = nil

    private var matchingBooks: [StoreBook] {
        var books = Array(allMatches.keys)

        let trimmedQuery = filterQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedQuery.isEmpty, let currentBook = vm.selectedBook, !books.contains(where: { $0.key == currentBook.key }) {
            books.append(currentBook)
        }

        books.sort(by: { $0.title < $1.title })

        if let currentBook = vm.selectedBook, let index = books.firstIndex(where: { $0.key == currentBook.key }) {
            let book = books.remove(at: index)
            books.insert(book, at: 0)
        }

        return books
    }

    var body: some View {
        #if os(iOS)
        NavigationStack {
            content
        }
        #else
        content
            .frame(minWidth: 300, idealWidth: 500)
        #endif
    }

    private var chipsView: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(matchingBooks, id: \.key) { book in
                        let count = allMatches[book]?.count ?? 0
                        let isSelected = (selectedBookKey == book.key)

                        Button {
                            HapticsManager.instance.trigger(.toggleSwitch)

                            withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                                selectedBookKey = book.key
                            }
                        } label: {
                            HStack(spacing: 6) {
                                if vm.selectedBook?.key == book.key {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.footnote)
                                        .transition(.scale.combined(with: .opacity))
                                }

                                Text("\(book.title) (\(count))")
                                    .font(DS.Typography.subheadline(fontDesign, weight: isSelected ? .semibold : .medium).monospacedDigit())
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                Capsule()
                                    .fill(isSelected ? DS.Colors.accent : DS.Colors.card)
                            )
                            .overlay(
                                Capsule()
                                    .strokeBorder(isSelected ? .clear : DS.Colors.cardBorder, lineWidth: 1)
                            )
                            .foregroundStyle(isSelected ? DS.Colors.onAccent : DS.Colors.textSecondary)
                        }
                        .buttonStyle(.plain)
                        .id(book.key)
                    }
                }
                .padding(.horizontal, DS.Spacing.lg)
                .padding(.vertical, 10)
            }
            .onChange(of: selectedBookKey) { _, newValue in
                withAnimation(.easeOut(duration: 0.25)) {
                    proxy.scrollTo(newValue, anchor: .center)
                }
            }
        }
    }

    private var selectedHymns: [StoreHymn] {
        guard let selectedKey = selectedBookKey,
              let book = matchingBooks.first(where: { $0.key == selectedKey }),
              let hymns = allMatches[book] else {
            return []
        }
        return hymns
    }

    private var resultsListView: some View {
        Group {
            if selectedHymns.isEmpty {
                Spacer()
                ContentUnavailableView.search(text: filterQuery)
                Spacer()
            } else {
                List {
                    Section {
                        ForEach(selectedHymns, id: \.id) { hymn in
                            NavigationLink(value: hymn) {
                                HymnListRow(hymn: hymn)
                            }
                            .listRowBackground(DS.Colors.card)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 7, leading: 14, bottom: 7, trailing: 14))
                        }
                    }
                }
                #if os(iOS)
                .listStyle(.insetGrouped)
                #endif
                .dsCanvasBackground()
            }
        }
    }

    private var content: some View {
        ZStack {
            DS.Colors.canvas
                .ignoresSafeArea()

            if filterQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                ContentUnavailableView(
                    LocalizedStringKey("Home.SearchHymns"),
                    systemImage: "magnifyingglass",
                    description: Text(LocalizedStringKey("Search.Empty.Prompt"))
                )
            } else {
                VStack(spacing: 0) {
                    chipsView
                    resultsListView
                }
            }
        }
        .navigationTitle(LocalizedStringKey("Navigation.Search"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .searchable(text: $filterQuery, prompt: Text(LocalizedStringKey("Home.SearchHymns")))
        .resignKeyboardOnDragGesture()
        .onChange(of: filterQuery) { _, query in
            searchTask?.cancel()
            searchTask = Task {
                try? await Task.sleep(nanoseconds: 150_000_000)
                guard !Task.isCancelled else { return }

                let matches = await vm.searchAllBooks(query: query)
                guard !Task.isCancelled else { return }

                allMatches = matches
                selectedBookKey = vm.selectedBook?.key ?? matchingBooks.first?.key
            }
        }
        .onDisappear {
            searchTask?.cancel()
        }
        .navigationDestination(for: StoreHymn.self) { hymn in
            HymnView(displayedHymn: hymn)
        }
        .task {
            AnalyticsManager.shared.logScreen(name: "SearchView")
        }
    }
}

#if DEBUG
struct SearchView_Previews: PreviewProvider {
    static var previews: some View {
        SearchView()
            .environmentObject(CISAppViewModel.sample)
            .preferredColorScheme(.dark)
    }
}
#endif
