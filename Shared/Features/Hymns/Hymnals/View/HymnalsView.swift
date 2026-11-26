//
//  HymnalsView.swift
//  ChristInSong
//
//  Created by Tinashe on 2020/07/14.
//

import SwiftUI

struct HymnalsView: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    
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
        
        // 1. Search filter
        if !terms.isEmpty {
            results = results.filter { book in
                terms.allSatisfy { term in
                    book.title.lowercased().contains(term) ||
                    book.language.lowercased().contains(term) ||
                    book.key.lowercased().contains(term)
                }
            }
        }
        
        // 2. Language filter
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
            ZStack(alignment: .bottom) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        
                        // SECTION 1: RECENT HYMNALS
                        if !recentBooks.isEmpty && filterQuery.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Text("RECENT HYMNALS")
                                        .font(.system(size: 11, weight: .bold))
                                        .tracking(0.6)
                                        .foregroundColor(.secondary)
                                    
                                    Spacer()
                                }
                                .padding(.horizontal, 16)
                                
                                ScrollView(.horizontal, showsIndicators: false) {
                                    LazyHStack(spacing: 16) {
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
                                                    Label("Open", systemImage: "book")
                                                }
                                                
                                                if !book.isSelected {
                                                    Button(role: .destructive) {
                                                        withAnimation(.spring(response: 0.3)) {
                                                            removeFromRecents(key: book.key)
                                                        }
                                                    } label: {
                                                        Label("Remove from Recents", systemImage: "minus.circle")
                                                    }
                                                }
                                            } preview: {
                                                HymnalBookCardView(book: book, style: .horizontalCard)
                                                    .padding(10)
                                            }
                                        }
                                    }
                                    .padding(.horizontal, 16)
                                }
                            }
                        }
                        
                        Spacer()
                        
                        // SECTION 2: ALL HYMNALS
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("ALL HYMNALS")
                                    .font(.system(size: 11, weight: .bold))
                                    .tracking(0.6)
                                    .foregroundColor(.secondary)
                                
                                Spacer()
                                
                                Text("\(filteredBooks.count)")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(.secondary)
                            }
                            .padding(.horizontal, 16)
                            .padding(.top, 4)
                            
                            if filteredBooks.isEmpty {
                                emptyStateView
                            } else {
                                LazyVStack(spacing: 0) {
                                    ForEach(filteredBooks) { book in
                                        bookRow(book)
                                    }
                                }
                            }
                        }
                    }
                    .padding(.top, 8)
                    .padding(.bottom, 80) // bottom inset for floating search bar
                }
                
                // Floating Bottom Search Bar
                floatingSearchBar
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // Leading: Dismiss Button
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: dismissAction) {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.primary)
                            .frame(width: 34, height: 34)
                            .background(Color(.secondarySystemBackground))
                            .clipShape(Circle())
                    }
                    .accessibilityLabel("Close")
                }
                
                // Principal: Nav Title
                ToolbarItem(placement: .principal) {
                    Text("Hymnals")
                        .font(.system(size: 17, weight: .bold))
                }
                
                // Trailing: Language Filter Menu
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            selectedLanguage = nil
                        } label: {
                            HStack {
                                Text("All Languages")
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
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(selectedLanguage != nil ? .accentColor : .primary)
                            .frame(width: 34, height: 34)
                            .background(Color(.secondarySystemBackground))
                            .clipShape(Circle())
                    }
                    .accessibilityLabel("Filter by Language")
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
    
    // MARK: - Book Row (All Hymnals List)
    @ViewBuilder
    private func bookRow(_ book: StoreBook) -> some View {
        Button {
            selectBook(book)
        } label: {
            HStack(spacing: 14) {
                // Miniature Book Cover
                HymnalBookCardView(book: book, style: .listThumbnail)
                
                // Title and Language
                VStack(alignment: .leading, spacing: 3) {
                    Text(book.title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.primary)
                        .lineLimit(1)
                    
                    Text(book.language)
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button {
                selectBook(book)
            } label: {
                Label("Open", systemImage: "book")
            }
        } preview: {
            HymnalBookCardView(book: book, style: .horizontalCard)
                .padding(10)
        }
    }
    
    // MARK: - Floating Search Bar
    private var floatingSearchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)
                .font(.system(size: 16))
            
            TextField("Search", text: $filterQuery)
                .font(.system(size: 15))
                .textFieldStyle(.plain)
            
            if !filterQuery.isEmpty {
                Button {
                    filterQuery = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                        .font(.system(size: 14))
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            Capsule()
                .fill(Color(.secondarySystemBackground))
                .shadow(color: Color.black.opacity(0.22), radius: 8, x: 0, y: 4)
        )
        .overlay(
            Capsule()
                .strokeBorder(Color.white.opacity(0.12), lineWidth: 0.8)
        )
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
    }
    
    // MARK: - Empty State View
    private var emptyStateView: some View {
        VStack(spacing: 14) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 38))
                .foregroundColor(.secondary)
            
            Text("No hymnals match '\(filterQuery)'")
                .font(.headline)
                .foregroundColor(.primary)
            
            Text("Try checking the spelling or clearing filters.")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding(32)
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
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
        dismissAction: { }
    )
    .preferredColorScheme(.dark)
}
