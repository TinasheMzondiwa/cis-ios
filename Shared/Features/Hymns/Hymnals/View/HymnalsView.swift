//
//  HymnalsView.swift
//  ChristInSong
//
//  Created by Tinashe on 2020/07/14.
//

import SwiftUI

struct HymnalsView: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dsFontDesign) private var fontDesign

    let books: [StoreBook]
    let action: (StoreBook) -> Void
    let dismissAction: () -> Void

    @State private var filterQuery: String = ""
    @State private var selectedLanguage: String? = nil

    @AppStorage("recentHymnals") private var recentHymnalsString: String = ""
    @AppStorage("pinnedHymnals") private var legacyPinnedHymnalsString: String = ""

    private var recentKeys: [String] {
        if !recentHymnalsString.isEmpty {
            return recentHymnalsString.split(separator: ",").map(String.init)
        }
        if !legacyPinnedHymnalsString.isEmpty {
            var legacyKeys = legacyPinnedHymnalsString.split(separator: ",").map(String.init)
            if let selected = books.first(where: { $0.isSelected }), !legacyKeys.contains(selected.key) {
                legacyKeys.insert(selected.key, at: 0)
            }
            return legacyKeys
        }
        if let selected = books.first(where: { $0.isSelected }) {
            return [selected.key]
        }
        return []
    }

    private var availableLanguages: [String] {
        Array(Set(books.map { $0.language })).sorted()
    }

    private func recordRecent(key: String) {
        var current = recentKeys
        current.removeAll(where: { $0 == key })
        current.insert(key, at: 0)
        if current.count > 10 {
            current = Array(current.prefix(10))
        }
        recentHymnalsString = current.joined(separator: ",")
    }

    private func removeFromRecents(key: String) {
        if let selected = books.first(where: { $0.isSelected }), selected.key == key {
            return
        }
        var current = recentKeys
        current.removeAll(where: { $0 == key })
        recentHymnalsString = current.joined(separator: ",")
    }

    private func selectBook(_ book: StoreBook) {
        recordRecent(key: book.key)
        AnalyticsManager.shared.logEvent("switch_hymnal", parameters: ["hymnal": book.key])
        HapticsManager.instance.trigger(.success)
        action(book)
    }

    // MARK: - Filtered Hymnals
    private var filteredBooks: [StoreBook] {
        let terms = filterQuery.lowercased().split(separator: " ")

        var results: [StoreBook] = books

        if !terms.isEmpty {
            results = results.filter { book in
                terms.allSatisfy { term in
                    book.title.lowercased().contains(term) ||
                    book.language.lowercased().contains(term) ||
                    book.key.lowercased().contains(term)
                }
            }
        }

        if let selectedLanguage = selectedLanguage {
            results = results.filter { $0.language == selectedLanguage }
        }

        return results
    }

    // MARK: - Recent Hymnals (Horizontal Shelf)
    private var recentBooks: [StoreBook] {
        var results: [StoreBook] = []
        for key in recentKeys {
            if let book = books.first(where: { $0.key == key }) {
                results.append(book)
            }
        }
        if let selectedLanguage = selectedLanguage {
            return results.filter { $0.language == selectedLanguage }
        }
        return results
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DS.Spacing.xl) {
                    // SECTION 1: RECENT HYMNALS
                    if !recentBooks.isEmpty && filterQuery.isEmpty {
                        VStack(alignment: .leading, spacing: DS.Spacing.sm) {
                            DSSectionHeader(title: "Hymnals.RecentHymnals", style: .overline)
                                .padding(.horizontal, DS.Spacing.lg)

                            ScrollView(.horizontal, showsIndicators: false) {
                                LazyHStack(spacing: DS.Spacing.md) {
                                    ForEach(recentBooks) { book in
                                        Button {
                                            selectBook(book)
                                        } label: {
                                            HymnalBookCardView(book: book, style: .horizontalCard)
                                        }
                                        .buttonStyle(.plain)
                                        .contextMenu {
                                            Button {
                                                selectBook(book)
                                            } label: {
                                                Label(LocalizedStringKey("Hymnals.Open"), systemImage: "book")
                                            }

                                            if !book.isSelected {
                                                Button(role: .destructive) {
                                                    withAnimation(.spring(response: 0.3)) {
                                                        removeFromRecents(key: book.key)
                                                    }
                                                } label: {
                                                    Label(LocalizedStringKey("Hymnals.RemoveFromRecents"), systemImage: "minus.circle")
                                                }
                                            }
                                        } preview: {
                                            HymnalBookCardView(book: book, style: .horizontalCard)
                                                .padding(10)
                                        }
                                    }
                                }
                                .padding(.horizontal, DS.Spacing.lg)
                            }
                        }
                    }

                    // SECTION 2: ALL HYMNALS
                    VStack(alignment: .leading, spacing: DS.Spacing.xs) {
                        DSSectionHeader(
                            title: "Hymnals.AllHymnals",
                            style: .overline,
                            trailing: "\(filteredBooks.count)"
                        )
                        .padding(.horizontal, DS.Spacing.lg)

                        if filteredBooks.isEmpty {
                            emptyStateView
                                .padding(.horizontal, DS.Spacing.lg)
                        } else {
                            DSCard(padding: 6) {
                                LazyVStack(spacing: 2) {
                                    ForEach(filteredBooks) { book in
                                        bookRow(book)
                                    }
                                }
                            }
                            .padding(.horizontal, DS.Spacing.lg)
                        }
                    }
                }
                .padding(.top, DS.Spacing.xs)
                .padding(.bottom, DS.Spacing.xxl)
            }
            .dsCanvasBackground()
            .navigationTitle(LocalizedStringKey("Hymnals"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .searchable(text: $filterQuery)
            .resignKeyboardOnDragGesture()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        HapticsManager.instance.trigger(.light)
                        dismissAction()
                    } label: {
                        SFSymbol.close.navButtonStyle()
                    }
                }

                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button {
                            selectedLanguage = nil
                        } label: {
                            HStack {
                                Text(LocalizedStringKey("Hymnals.AllLanguages"))
                                if selectedLanguage == nil {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }

                        Divider()

                        ForEach(availableLanguages, id: \.self) { lang in
                            let count = books.filter { $0.language == lang }.count
                            Button {
                                selectedLanguage = lang
                            } label: {
                                HStack {
                                    Text("\(lang) (\(count))")
                                    if selectedLanguage == lang {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    } label: {
                        Image(systemName: selectedLanguage != nil ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                            .foregroundStyle(selectedLanguage != nil ? DS.Colors.accent : DS.Colors.textPrimary)
                    }
                    .accessibilityLabel(Text(LocalizedStringKey("Hymnals.FilterByLanguage")))
                }
            }
            .onAppear {
                if recentHymnalsString.isEmpty && !legacyPinnedHymnalsString.isEmpty {
                    var legacyKeys = legacyPinnedHymnalsString.split(separator: ",").map(String.init)
                    if let selected = books.first(where: { $0.isSelected }), !legacyKeys.contains(selected.key) {
                        legacyKeys.insert(selected.key, at: 0)
                    }
                    recentHymnalsString = legacyKeys.joined(separator: ",")
                }
            }
        }
    }

    // MARK: - Book Row (All Hymnals Card)
    @ViewBuilder
    private func bookRow(_ book: StoreBook) -> some View {
        Button {
            selectBook(book)
        } label: {
            HStack(spacing: 14) {
                HymnalBookCardView(book: book, style: .listThumbnail)

                VStack(alignment: .leading, spacing: 3) {
                    Text(book.title)
                        .font(DS.Typography.rowTitle(fontDesign, weight: .semibold))
                        .foregroundStyle(DS.Colors.textPrimary)
                        .lineLimit(1)

                    Text(book.language)
                        .font(DS.Typography.footnote(fontDesign))
                        .foregroundStyle(DS.Colors.textSecondary)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                if book.isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(DS.Colors.accent)
                } else {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(DS.Colors.textTertiary)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button {
                selectBook(book)
            } label: {
                Label(LocalizedStringKey("Hymnals.Open"), systemImage: "book")
            }
        } preview: {
            HymnalBookCardView(book: book, style: .horizontalCard)
                .padding(10)
        }
    }

    // MARK: - Empty State View
    private var emptyStateView: some View {
        DSCard(padding: DS.Spacing.xl) {
            VStack(spacing: 12) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 34, weight: .medium))
                    .foregroundStyle(DS.Colors.textTertiary)

                Text(String(format: NSLocalizedString("Hymnals.Empty.Title", comment: ""), filterQuery))
                    .font(DS.Typography.cardTitle(fontDesign))
                    .foregroundStyle(DS.Colors.textPrimary)
                    .multilineTextAlignment(.center)

                Text(LocalizedStringKey("Hymnals.Empty.Subtitle"))
                    .font(DS.Typography.subheadline(fontDesign))
                    .foregroundStyle(DS.Colors.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.top, DS.Spacing.lg)
    }
}

#Preview {
    HymnalsView(
        books: [
            .init(key: "cis", language: "English", title: "Christ In Song", isSelected: true),
            .init(key: "adventlofliedere", language: "Afrikaans", title: "Advent Lofliedere"),
            .init(key: "donnezluigloire", language: "Français", title: "Donnez-Lui Gloire"),
            .init(key: "himnarioadventista", language: "Español", title: "Himnario Adventista"),
            .init(key: "hinarioadventista", language: "Português", title: "Hinário Adventista"),
            .init(key: "shona", language: "Shona", title: "Kristu MuNzwiyo")
        ],
        action: { _ in },
        dismissAction: {}
    )
    .preferredColorScheme(.dark)
}
