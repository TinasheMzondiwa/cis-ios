//
//  CISAppViewModel.swift
//  iOS
//
//  Created by George Nyakundi on 10/03/2023.
//

import Foundation

final class CISAppViewModel: ObservableObject {
    // MARK: - Properties
    private var store: Store
    private let contentService: HymnContentFetching
    private let isLyricsRefreshEnabled: () async -> Bool
    private var hymnsCache: [String: [StoreHymn]] = [:]
    private var hymnCountsCache: [String: Int] = [:]
    
    // MARK: - Published properties
    @Published var isLoadingStore: Bool = true
    @Published var allBooks: [StoreBook] = []
    @Published var allCollections: [StoreCollection] = []
    @Published var hymnsFromSelectedBook: [StoreHymn] = []
    @Published var selectedBook: StoreBook?
    @Published var selectedHymn: StoreHymn?
    @Published var selectedBookTitle: String?
    @Published var bookSelectionShown: Bool = false
    @Published var collectionsSheetShown: Bool = false
    
    @Published var bookSearchQuery: String = ""
    
    // MARK: - Initialization
    init(
        store: Store,
        contentService: HymnContentFetching = HymnContentService(),
        isLyricsRefreshEnabled: @escaping () async -> Bool = { false }
    ) {
        self.store = store
        self.contentService = contentService
        self.isLyricsRefreshEnabled = isLyricsRefreshEnabled
        self.store.onStoreLoaded = { [weak self] in
            self?.isLoadingStore = false
            self?.refreshAppContent()
        }
    }
    
    // MARK: - Functions
    
    func refreshAppContent() {
        hymnsCache.removeAll()
        hymnCountsCache.removeAll()
        fetchAllBooks()
        allCollections = fetchAllCollections()
    }
    
    /// Fetch all books from the `config.json` file
    /// It's important that this file is updated with the right key names otherwise this might lead to
    /// an inconsistent app state.
    func fetchAllBooks() {
        allBooks = store.retrieveAllBooks()
        if !allBooks.isEmpty {
            let defaultKey = LocaleDefaultBookResolver.defaultBookKey()
            
            if store.retrieveSelectedBook() == nil {
                store.setSelectedBook(to: defaultKey)
            }
            
            let selectedBookKey = store.retrieveSelectedBook() ?? defaultKey
            
            selectedBook = allBooks.first(where: { $0.key == selectedBookKey }) ?? allBooks.first
            
            // Fetch all the hymns from the selected book
            if let activeKey = selectedBook?.key, let fetchedHymns = fetchHymns(from: activeKey) {
                hymnsFromSelectedBook = fetchedHymns
            }
            
        } else {
            print("We're unable to fetch books, file is missing or corrupt")
            // TODO: To fix
            // We're unable to fetch books, file is missing or corrupt
            // Handle this scenario
        }
    }
    
    func fetchHymns(from bookKey: String) -> [StoreHymn]? {
        if let cached = hymnsCache[bookKey] {
            return cached
        }
        guard let fetched = store.retrieveHymns(from: bookKey) else { return nil }
        hymnsCache[bookKey] = fetched
        hymnCountsCache[bookKey] = fetched.count
        return fetched
    }
    
    /// Fetches the latest published copy of a hymn and saves it if it changed.
    /// - Returns: the stored hymn, or `nil` if it couldn't be checked.
    @MainActor
    func refreshHymn(_ hymn: StoreHymn) async -> StoreHymn? {
        guard await isLyricsRefreshEnabled(), !Task.isCancelled,
              let content = await contentService.fetchContent(book: hymn.book, number: hymn.number),
              let latest = await store.updateHymn(book: hymn.book, number: hymn.number, with: content)
        else { return nil }
        
        replaceLoadedCopies(with: latest)
        return latest
    }
    
    /// Swaps in one hymn without reloading, which would reset the sort order.
    private func replaceLoadedCopies(with hymn: StoreHymn) {
        func isOutdated(_ other: StoreHymn) -> Bool { other.id == hymn.id && other != hymn }
        
        if let index = hymnsCache[hymn.book]?.firstIndex(where: isOutdated) {
            hymnsCache[hymn.book]?[index] = hymn
        }
        if let index = hymnsFromSelectedBook.firstIndex(where: isOutdated) {
            hymnsFromSelectedBook[index] = hymn
        }
        if allCollections.contains(where: { $0.hymns?.contains(where: isOutdated) == true }) {
            allCollections = allCollections.map { collection in
                StoreCollection(
                    id: collection.id,
                    title: collection.title,
                    dateCreated: collection.dateCreated,
                    about: collection.about,
                    hymns: collection.hymns?.map { isOutdated($0) ? hymn : $0 }
                )
            }
        }
    }
    
    func countOfHymns(in bookKey: String) -> Int {
        if let cached = hymnCountsCache[bookKey] {
            return cached
        }
        if let cachedHymns = hymnsCache[bookKey] {
            hymnCountsCache[bookKey] = cachedHymns.count
            return cachedHymns.count
        }
        let count = store.countOfHymns(in: bookKey)
        if count > 0 {
            hymnCountsCache[bookKey] = count
        }
        return count
    }
    
    func fetchAllCollections() -> [StoreCollection]{
        store.retrieveAllCollections()
    }
    
    enum Sort: String {
        case number
        case titleStr
    }
    
    func toggleHymnsSorting(using option: Sort) {
        let initialList = hymnsFromSelectedBook
        let sortedList = initialList.sorted {
            switch option {
            case .titleStr:
                return $0.title < $1.title
            default:
                return $0.number < $1.number
            }
        }
        hymnsFromSelectedBook = sortedList
    }
    
    func get(similarHymnTo hymn: StoreHymn,from book: StoreBook) -> StoreHymn? {
        let hymns = store.retrieveHymns(from: book.key)
        
        return hymns?.first(where: {$0.number == hymn.number})
    }
    
    func getNextOrPreviousHymn(to hymn: StoreHymn, swipeDirection: SwipeDirection) -> StoreHymn? {
        let hymns = store.retrieveHymns(from: hymn.book)
        switch swipeDirection {
        case .forward:
            return hymns?.first(where: {$0.number == hymn.number + 1})
        case .backward:
            return hymns?.first(where: {$0.number == hymn.number - 1})
        }
    }
    
    func setSelectedHymn(to hymn: StoreHymn) {
        selectedHymn = hymn
    }
    
    func toggle(hymn: StoreHymn, collection: StoreCollection) {
        store.toggle(hymn: hymn, in: collection)
        refreshAppContent()
    }
    
    func addCollection(with title: String, and about: String?){
        
        // Check if title is empty
        if title.trimmed.isEmpty {
            return
        }
        let aboutStr = about?.trimmingCharacters(in: .whitespacesAndNewlines)
        store.createCollection(with: title, and: aboutStr)
        allCollections = store.retrieveAllCollections()
    }
    
    func toggleBookSelectionSheet() {
        bookSelectionShown.toggle()
    }
    
    func toggleCollectionSheetVisibility() {
        collectionsSheetShown.toggle()
    }
    
    func setSelectedBook(to storeBook: StoreBook) {
        toggleBookSelectionSheet()
        guard let selectedBook else { return }
        guard storeBook.key != selectedBook.key else { return }
        
        store.setSelectedBook(to: storeBook.key)
        
        fetchAllBooks()
    }
    
    func removeCollection(with id: UUID) {
        store.removeCollection(with: id)
        allCollections = fetchAllCollections()
    }
    
    func removeHymn(with id: UUID, fromCollectionId collectionId: UUID) {
        store.removeHymn(with: id, from: collectionId)
        allCollections = fetchAllCollections()
    }
    
    @MainActor
    func searchAllBooks(query: String) async -> [StoreBook: [StoreHymn]] {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedQuery.isEmpty else { return [:] }
        
        var recentHymnalsString = UserDefaults.standard.string(forKey: "recentHymnals") ?? ""
        if recentHymnalsString.isEmpty {
            let legacyPinned = UserDefaults.standard.string(forKey: "pinnedHymnals") ?? ""
            if !legacyPinned.isEmpty {
                recentHymnalsString = legacyPinned
                UserDefaults.standard.set(legacyPinned, forKey: "recentHymnals")
            }
        }
        let recentKeys = recentHymnalsString.isEmpty
            ? []
            : recentHymnalsString.split(separator: ",").map(String.init)
        
        var booksToSearch: [StoreBook] = []
        if let selected = selectedBook {
            booksToSearch.append(selected)
        }
        for book in allBooks {
            if recentKeys.contains(book.key) && !booksToSearch.contains(where: { $0.key == book.key }) {
                booksToSearch.append(book)
            }
        }
        
        var booksWithHymns: [(StoreBook, [StoreHymn])] = []
        for book in booksToSearch {
            let hymns: [StoreHymn]
            if let cached = hymnsCache[book.key] {
                hymns = cached
            } else if let fetched = fetchHymns(from: book.key) {
                hymnsCache[book.key] = fetched
                hymns = fetched
            } else {
                hymns = []
            }
            booksWithHymns.append((book, hymns))
        }
        
        let normalizedQuery = trimmedQuery.normalizedForSearch
        let filteredResults = await Task.detached(priority: .userInitiated) {
            var results: [StoreBook: [StoreHymn]] = [:]
            
            for (book, hymns) in booksWithHymns {
                let filtered = hymns.filter { hymn in
                    if !normalizedQuery.isEmpty && (hymn.normalizedTitle.contains(normalizedQuery) || hymn.normalizedLyrics.contains(normalizedQuery)) {
                        return true
                    }
                    return "\(hymn.number) - \(hymn.title)".localizedCaseInsensitiveContains(trimmedQuery) ||
                    hymn.lyrics.contains(where: { lyric in
                        lyric.lines.contains(where: { line in
                            line.localizedCaseInsensitiveContains(trimmedQuery)
                        })
                    })
                }
                if !filtered.isEmpty {
                    results[book] = filtered
                }
            }
            return results
        }.value
        
        return filteredResults
    }
    
    @MainActor
    func searchHymns(query: String, in bookKey: String? = nil, prioritizedBookKey: String? = nil) async -> [(book: StoreBook, hymn: StoreHymn)] {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedQuery.isEmpty else { return [] }
        
        let targetSelectedKey = prioritizedBookKey ?? bookKey ?? selectedBook?.key
        
        let booksToSearch: [StoreBook]
        if let bookKey = bookKey, let book = allBooks.first(where: { $0.key == bookKey }) {
            booksToSearch = [book]
        } else {
            if let targetSelectedKey = targetSelectedKey, let selected = allBooks.first(where: { $0.key == targetSelectedKey }) {
                booksToSearch = [selected] + allBooks.filter { $0.key != targetSelectedKey }
            } else {
                booksToSearch = allBooks
            }
        }
        
        var booksWithHymns: [(StoreBook, [StoreHymn])] = []
        for book in booksToSearch {
            let hymns: [StoreHymn]
            if let cached = hymnsCache[book.key] {
                hymns = cached
            } else if let fetched = fetchHymns(from: book.key) {
                hymnsCache[book.key] = fetched
                hymns = fetched
            } else {
                hymns = []
            }
            booksWithHymns.append((book, hymns))
        }
        
        let queryNumber = Int(trimmedQuery)
        let normalizedQuery = trimmedQuery.normalizedForSearch
        
        return await Task.detached(priority: .userInitiated) {
            var selectedExact: [(book: StoreBook, hymn: StoreHymn)] = []
            var selectedStartsWith: [(book: StoreBook, hymn: StoreHymn)] = []
            var selectedTitle: [(book: StoreBook, hymn: StoreHymn)] = []
            var selectedLyrics: [(book: StoreBook, hymn: StoreHymn)] = []
            
            var otherExact: [(book: StoreBook, hymn: StoreHymn)] = []
            var otherStartsWith: [(book: StoreBook, hymn: StoreHymn)] = []
            var otherTitle: [(book: StoreBook, hymn: StoreHymn)] = []
            var otherLyrics: [(book: StoreBook, hymn: StoreHymn)] = []
            
            for (book, hymns) in booksWithHymns {
                let isSelected = (book.key == targetSelectedKey)
                
                for hymn in hymns {
                    if let qNum = queryNumber, hymn.number == qNum {
                        if isSelected {
                            selectedExact.append((book, hymn))
                        } else {
                            otherExact.append((book, hymn))
                        }
                    } else if "\(hymn.number)".starts(with: trimmedQuery) {
                        if isSelected {
                            selectedStartsWith.append((book, hymn))
                        } else {
                            otherStartsWith.append((book, hymn))
                        }
                    } else if (!normalizedQuery.isEmpty && (hymn.normalizedTitle.contains(normalizedQuery) || hymn.title.normalizedForSearch.contains(normalizedQuery))) || hymn.title.localizedCaseInsensitiveContains(trimmedQuery) {
                        if isSelected {
                            selectedTitle.append((book, hymn))
                        } else {
                            otherTitle.append((book, hymn))
                        }
                    } else if (!normalizedQuery.isEmpty && hymn.normalizedLyrics.contains(normalizedQuery)) || hymn.lyrics.contains(where: { $0.lines.contains(where: { $0.localizedCaseInsensitiveContains(trimmedQuery) }) }) {
                        if isSelected {
                            selectedLyrics.append((book, hymn))
                        } else {
                            otherLyrics.append((book, hymn))
                        }
                    }
                }
            }
            
            let selectedResults = selectedExact + selectedStartsWith + selectedTitle + selectedLyrics
            let otherResults = otherExact + otherStartsWith + otherTitle + otherLyrics
            
            return selectedResults + otherResults
        }.value
    }
    
    enum SwipeDirection {
        case forward
        case backward
    }
}

class PreviewStore: Store {
    var onStoreLoaded: (() -> Void)?
    
    func countOfHymns(in book: String) -> Int {
        return retrieveHymns(from: book)?.count ?? 0
    }
    
    func retrieveAllBooks() -> [StoreBook] {
        return [
            StoreBook(key: "english", language: "English", title: "Christ In Song", isSelected: true, refrainLabel: "Chorus"),
            StoreBook(key: "swahili", language: "Swahili", title: "Nyimbo Za Kristo", isSelected: false, refrainLabel: "Kibwagizo")
        ]
    }
    
    func retrieveHymns(from book: String) -> [StoreHymn]? {
        let dummyLyric1 = StoreLyric(type: "verse", index: 1, lines: ["There's a land that is fairer than day,", "And by faith we can see it afar;"])
        let dummyLyric2 = StoreLyric(type: "refrain", index: nil, lines: ["In the sweet by and by,", "We shall meet on that beautiful shore."])
        
        return [
            StoreHymn(
                id: UUID(),
                title: "Sweet By And By",
                lyrics: [dummyLyric1, dummyLyric2],
                book: "english",
                number: 428,
                titleEnglish: "By and by, sweet",
                hymnalReferences: "CIS 23 (1990)",
            ),
            StoreHymn(
                id: UUID(),
                title: "O For A Thousand Tongues",
                lyrics: [dummyLyric1],
                book: "english",
                number: 1,
                titleEnglish: nil,
                hymnalReferences: nil,
            )
        ]
    }
    
    func retrieveSelectedBook() -> String? { "english" }
    func setSelectedBook(to bookName: String) {}
    func retrieveAllCollections() -> [StoreCollection] { [] }
    func createCollection(with title: String, and about: String?) {}
    func removeCollection(with id: UUID) {}
    func removeHymn(with id: UUID, from collectionID: UUID) {}
    func toggle(hymn: StoreHymn, in collection: StoreCollection) {}
    func updateHymn(book: String, number: Int, with content: HymnContent) async -> StoreHymn? { nil }
}

extension CISAppViewModel {
    static var sample: CISAppViewModel {
        let store = PreviewStore()
        let vm = CISAppViewModel(store: store)
        vm.isLoadingStore = false
        store.onStoreLoaded?()
        return vm
    }
}
