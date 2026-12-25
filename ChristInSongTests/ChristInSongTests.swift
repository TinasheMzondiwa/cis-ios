//
//  ChristInSongTests.swift
//  ChristInSongTests
//
//  Created by George Nyakundi on 10/03/2023.
//

import XCTest
@testable import ChristInSong

final class ChristInSongTests: XCTestCase {

    func test_init_performsOrderedFetch_of_booksHymnsCollections() {
        let (_, store) = makeSUT()
        XCTAssertEqual(store.messages, [
            .retrieveAllBooks,
            .retrieveAllCollections]
        )
    }
    
    func test_fetchAllBooks_receivesBooksReturnedFromStore() {
        let (sut, store) = makeSUT()
        store.completeFetchAllBooks(with: [.book()])
        sut.fetchAllBooks()
        
        XCTAssertEqual(sut.allBooks, [.book()])
    }
    
    func test_fetchAllBooks_checksForDefaultBook_and_setsDefaultBookIfIsNil() {
        let (sut, store) = makeSUT()
        store.completeFetchAllBooks(with: [.book()])
        // NOTE: This adds an extra call to `retrieveAllBooks`
        // Improvement will be to make the call asynchronous and make `fetchAllBooks` return a list of books or an error
        sut.fetchAllBooks()
        
        XCTAssertEqual(store.messages, [
            // Calls from `init`
            .retrieveAllBooks,
            .retrieveAllCollections,
            // Calls from `fetchAllBooks`
            .retrieveAllBooks,
            .retrieveSelectedBook,
            .setSelectedBook(.defaultBookKey),
            .retrieveSelectedBook,
            .retrieveHymns(.defaultBookKey)]
        )
        
        XCTAssertEqual(sut.selectedBook, .book())
        XCTAssertEqual(sut.allBooks, [.book()])
    }
    
    func test_fetchHymns_fromDefaultBook_returnsAllHymnsFromBookFromTheStore() {
        let (sut, store) = makeSUT()
        let fetchedHymns = sut.fetchHymns(from: .defaultBookKey)
        XCTAssertEqual(fetchedHymns, store.hymnsFromSelectedBook)
        
        XCTAssertEqual(store.messages, [
            // Calls from `init`
            .retrieveAllBooks,
            .retrieveAllCollections,
            
            // Call from `fetchHymns(from: .defaultBookKey)`
            .retrieveHymns(.defaultBookKey)
        ])
    }
    
    func test_fetchHymns_fromAnNonExistentBook_returnsNil_when_storeRespondsWithNil() {
        let (sut, store) = makeSUT()
        let fetchedHymns = sut.fetchHymns(from: .nonExistentBook)
        XCTAssertNil(fetchedHymns)
        XCTAssertEqual(fetchedHymns, store.hymnsFromSelectedBook)
    }
    
    func test_fetchAllCollections_returnsEmptyList_whenTheStoreRespondsWithNil() {
        let (sut, store) = makeSUT()
        store.completeFetchAllCollections(with: nil)
        let fetchedCollections = sut.fetchAllCollections()
        
        XCTAssertEqual(fetchedCollections,[])
        
        XCTAssertEqual(store.messages, [
            // Calls from `init`
            .retrieveAllBooks,
            .retrieveAllCollections,
            
            .retrieveAllCollections]
        )
    }
    
    func test_fetchAllCollections_returnsListOfCollections_whenTheStoreRespondsWithAListOfCollection() {
        let (sut, store) = makeSUT()
        let id = UUID()
        let collection: StoreCollection = .collection(id)
        store.completeFetchAllCollections(with: [collection])
        let fetchedCollections = sut.fetchAllCollections()
        
        XCTAssertEqual(fetchedCollections,[collection])
        
        XCTAssertEqual(store.messages, [
            // Calls from `init`
            .retrieveAllBooks,
            .retrieveAllCollections,
            
            .retrieveAllCollections]
        )
    }
    
    func test_get_similarHymn_returnsNIL_WhenSimilarHymnIsNotFound() {
        let firstBook: StoreBook = .book()
        let secondBook: StoreBook = .book(key: .secondBookKey, language: .secondLanguage, title: .secondLanguage)
        let firstHymn: StoreHymn = .hymn(number: 1, book: .defaultBookKey)
        let secondHymn: StoreHymn = .hymn(number: 1, book: .secondBookKey)
        let thirdHymn: StoreHymn = .hymn(number: 2, book: .defaultBook)
        
        let (sut, store) = makeSUT()
        store.completeFetchAllBooks(with: [firstBook, secondBook])
        store.populateAllHymns(with: [firstHymn, secondHymn, thirdHymn])
        
        let fetchedHymn = sut.get(similarHymnTo: thirdHymn, from: secondBook)
        XCTAssertEqual(fetchedHymn, nil)
    }
    
    func test_get_similarHymn_returnsHymn_WhenSimilarHymnIsFound() {
        let firstBook: StoreBook = .book()
        let secondBook: StoreBook = .book(key: .secondBookKey, language: .secondLanguage, title: .secondLanguage)
        let firstHymn: StoreHymn = .hymn(number: 1, book: .defaultBookKey)
        let secondHymn: StoreHymn = .hymn(number: 1, book: .secondBookKey)
        let thirdHymn: StoreHymn = .hymn(number: 2, book: .defaultBook)
        
        let (sut, store) = makeSUT()
        store.completeFetchAllBooks(with: [firstBook, secondBook])
        store.populateAllHymns(with: [firstHymn, secondHymn, thirdHymn])
        
        let fetchedHymn = sut.get(similarHymnTo: firstHymn, from: secondBook)
        XCTAssertEqual(fetchedHymn, secondHymn)
    }
    
    func test_addCollection_savesCollectionWithTitleAndEmptyDescription() {
        let (sut, store) = makeSUT()
        let title = "Awesome Collection"
        
        sut.addCollection(with: title, and: nil)
        XCTAssertEqual(store.messages, [
            // Calls from `init`
            .retrieveAllBooks,
            .retrieveAllCollections,
            
            .createCollection(title, nil),
            .retrieveAllCollections
        ])
    }
    
    func test_SetSelectedBook_messagesStore_withBookKey() {
        let(sut, store) = makeSUT()
        sut.selectedBook = .book()
        let anotetherBook: StoreBook = .book(key: "another-key", language: "Special Language")
        
        sut.setSelectedBook(to: anotetherBook)
        
        XCTAssertEqual(store.messages, [
            .retrieveAllBooks,
            .retrieveAllCollections,
            .setSelectedBook("another-key"),
            .retrieveAllBooks
        ])
    }
    
    func test_removeCollection_messagesStoreWithTheRespectiveCollectionID() {
        let (sut, store) = makeSUT()
        let collectionId: UUID = UUID()
        
        sut.removeCollection(with: collectionId)
        
        XCTAssertEqual(store.messages, [
            .retrieveAllBooks,
            .retrieveAllCollections,
            .removeCollection(collectionId),
            .retrieveAllCollections
        ])
    }
    
    func test_setSelectedHymn() {
        let (sut, _) = makeSUT()
        let hymn: StoreHymn = .hymn()
        
        sut.setSelectedHymn(to: hymn)
        
        XCTAssertEqual(sut.selectedHymn, hymn)
    }
    
    func test_toggleBookSelectionSheet() {
        let (sut, _) = makeSUT()
        let currentToggle = sut.bookSelectionShown
        
        sut.toggleBookSelectionSheet()
        XCTAssertEqual(sut.bookSelectionShown, !currentToggle)
    }
    
    func test_toggleCollectionSheetVisibility() {
        let (sut, _) = makeSUT()
        let currentToggleStatus = sut.collectionsSheetShown
        
        sut.toggleCollectionSheetVisibility()
        XCTAssertEqual(sut.collectionsSheetShown, !currentToggleStatus)
    }
    
    func test_toggleBookSelectionShown() {
        let (sut, _) = makeSUT()
        let currentToggleStatus = sut.bookSelectionShown
        
        sut.toggleBookSelectionSheet()
        XCTAssertEqual(sut.bookSelectionShown, !currentToggleStatus)
    }
    
    func test_toggleHymn_inCollection_messagesStoreWithHymnAndCollection() {
        let hymn: StoreHymn = .hymn()
        let collection: StoreCollection = .collection()
        
        let (sut, store) = makeSUT()
        sut.toggle(hymn: hymn, collection: collection )
        
        XCTAssertEqual(store.messages, [
            .retrieveAllBooks,
            .retrieveAllCollections,
            .toggle(hymn, collection),
            .retrieveAllBooks,
            .retrieveAllCollections
        ])
    }
    
    func test_removeHymn_fromCollection_messagesStore() {
        let hymn: StoreHymn = .hymn()
        let collection: StoreCollection = .collection()
        
        let (sut, store) = makeSUT()
        sut.removeHymn(with: hymn.id, fromCollectionId: collection.id)
        
        XCTAssertEqual(store.messages, [
            .retrieveAllBooks,
            .retrieveAllCollections,
            .removeHym(hymn.id, collection.id),
            .retrieveAllCollections ])
    }
    
    func test_allConfiguredHymnals_areBundledAndDecodable() {
        struct ConfigBook: Decodable {
            let key: String
            let title: String
            let language: String
        }
        struct BundledHymn: Decodable {
            let title: String
            let number: Int
            let lyrics: [StoreLyric]
        }
        
        var books: [ConfigBook] = []
        FileLoader<[ConfigBook]>(fromFile: "config").load { result in
            if case let .success(loaded) = result {
                books = loaded
            }
        }
        
        XCTAssertFalse(books.isEmpty, "Expected config.json to load books")
        let keys = Set(books.map(\.key))
        XCTAssertTrue(keys.contains("luganda"), "Expected luganda in config.json")
        XCTAssertTrue(keys.contains("silozi"), "Expected silozi in config.json")
        
        for book in books {
            var hymns: [BundledHymn] = []
            FileLoader<[BundledHymn]>(fromFile: book.key).load { result in
                if case let .success(loaded) = result {
                    hymns = loaded
                }
            }
            XCTAssertFalse(hymns.isEmpty, "Expected bundled JSON hymns for book '\(book.key)'")
            if book.key == "luganda" {
                XCTAssertEqual(hymns.count, 241)
            } else if book.key == "silozi" {
                XCTAssertEqual(hymns.count, 381)
            }
        }
    }
    
    /// Not every release has What's New notes, so this can be older than the app version.
    private func latestChangelogVersion(in content: String) throws -> String {
        let heading = try XCTUnwrap(content.components(separatedBy: .newlines).first { $0.hasPrefix("# ") })
        return heading.dropFirst(2).trimmingCharacters(in: .whitespaces)
    }
    
    func test_whatsNewChangelog_parsesLatestVersionItems() throws {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "changelog", withExtension: "md"))
        let version = try latestChangelogVersion(in: String(contentsOf: url, encoding: .utf8))
        let items = ChangelogParser.getWhatsNewItems(for: version)
        XCTAssertFalse(items.isEmpty, "Expected changelog.md to contain items for \(version)")
        XCTAssertTrue(items.allSatisfy { !$0.title.isEmpty && !$0.description.isEmpty && !$0.iconName.isEmpty })

        let items350 = ChangelogParser.getWhatsNewItems(for: "3.5.0")
        let combined350 = items350.map { "\($0.title) \($0.description)" }.joined(separator: " ")
        XCTAssertTrue(combined350.contains("Luganda") || combined350.contains("luganda"))
        XCTAssertTrue(combined350.contains("Silozi") || combined350.contains("silozi"))
    }
    
    func test_localizations_allLanguagesHaveKeyAndFormatParityWithEnglish() throws {
        let languages = ["fr", "es", "pt"]
        let enURL = try XCTUnwrap(Bundle.main.url(forResource: "Localizable", withExtension: "strings", subdirectory: nil, localization: "en"))
        let enDict = try XCTUnwrap(NSDictionary(contentsOf: enURL) as? [String: String])
        XCTAssertFalse(enDict.isEmpty)
        
        let formatRegex = try NSRegularExpression(pattern: "%(?:\\d+\\$)?(?:lld|ld|d|@|f|\\.\\df)")
        func specifiers(in value: String) -> [String] {
            let range = NSRange(value.startIndex..<value.endIndex, in: value)
            return formatRegex.matches(in: value, range: range).compactMap {
                Range($0.range, in: value).map { String(value[$0]) }
            }
        }
        
        for lang in languages {
            let url = try XCTUnwrap(
                Bundle.main.url(forResource: "Localizable", withExtension: "strings", subdirectory: nil, localization: lang),
                "Missing Localizable.strings for localization '\(lang)'"
            )
            let dict = try XCTUnwrap(NSDictionary(contentsOf: url) as? [String: String])
            
            let missingKeys = Set(enDict.keys).subtracting(dict.keys)
            XCTAssertTrue(missingKeys.isEmpty, "Localization '\(lang)' is missing keys: \(missingKeys.sorted())")
            
            for (key, enValue) in enDict {
                let localizedValue = try XCTUnwrap(dict[key], "Missing value for key '\(key)' in '\(lang)'")
                XCTAssertFalse(localizedValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "Empty value for key '\(key)' in '\(lang)'")
                XCTAssertEqual(
                    specifiers(in: localizedValue),
                    specifiers(in: enValue),
                    "Format specifier mismatch for key '\(key)' in '\(lang)'"
                )
            }
        }
    }
    
    func test_localizedChangelogs_parseLatestVersionItems() throws {
        var versions: Set<String> = []
        for lang in ["en", "fr", "es", "pt"] {
            let url = try XCTUnwrap(
                Bundle.main.url(forResource: "changelog", withExtension: "md", subdirectory: nil, localization: lang),
                "Missing changelog.md for localization '\(lang)'"
            )
            let content = try String(contentsOf: url, encoding: .utf8)
            let version = try latestChangelogVersion(in: content)
            versions.insert(version)
            let items = ChangelogParser.parse(for: version, from: content)
            XCTAssertFalse(items.isEmpty, "Expected changelog.md (\(lang)) to contain items for \(version)")
        }
        XCTAssertEqual(versions.count, 1, "Every language should have notes for the same latest version")
    }
    
    func test_localeDefaultBook_selectsMatchingHymnal() {
        XCTAssertEqual(LocaleDefaultBookResolver.defaultBookKey(preferredLanguages: ["fr-FR"], isTVOS: false), "dg")
        XCTAssertEqual(LocaleDefaultBookResolver.defaultBookKey(preferredLanguages: ["fr-CA"], isTVOS: true), "dg")
        XCTAssertEqual(LocaleDefaultBookResolver.defaultBookKey(preferredLanguages: ["es-MX"], isTVOS: false), "es")
        XCTAssertEqual(LocaleDefaultBookResolver.defaultBookKey(preferredLanguages: ["es-ES"], isTVOS: true), "es")
        XCTAssertEqual(LocaleDefaultBookResolver.defaultBookKey(preferredLanguages: ["pt-BR"], isTVOS: false), "pt")
        XCTAssertEqual(LocaleDefaultBookResolver.defaultBookKey(preferredLanguages: ["pt-PT"], isTVOS: true), "pt")
        XCTAssertEqual(LocaleDefaultBookResolver.defaultBookKey(preferredLanguages: ["en-US"], isTVOS: false), "english")
        XCTAssertEqual(LocaleDefaultBookResolver.defaultBookKey(preferredLanguages: ["en-US"], isTVOS: true), "sdah")
    }

    func test_searchLyricPreview_returnsOpeningLinesOrMatchingDeeperCouplet() {
        let hymn = StoreHymn(
            id: UUID(),
            title: "Sweet By And By",
            lyrics: [
                StoreLyric(type: "verse", index: 1, lines: [
                    "There’s a land that is fairer than day,",
                    "And by faith we can see it afar;",
                    "For the Father waits over the way",
                    "To prepare us a dwelling place there."
                ]),
                StoreLyric(type: "refrain", index: nil, lines: [
                    "In the sweet by and by,",
                    "We shall meet on that beautiful shore."
                ]),
                StoreLyric(type: "verse", index: 2, lines: [
                    "We shall sing on that beautiful shore",
                    "The melodious songs of the blest,"
                ])
            ],
            book: "english",
            number: 428,
            titleEnglish: nil,
            hymnalReferences: nil
        )

        let titleMatchPreview = hymn.searchLyricPreview(matching: "Sweet By")
        XCTAssertEqual(titleMatchPreview.lines, [
            "There’s a land that is fairer than day,",
            "And by faith we can see it afar;"
        ])
        XCTAssertNil(titleMatchPreview.sectionLabel)

        let chorusPreview = hymn.searchLyricPreview(matching: "beautiful shore", refrainLabel: "Chorus")
        XCTAssertEqual(chorusPreview.lines, [
            "In the sweet by and by,",
            "We shall meet on that beautiful shore."
        ])
        XCTAssertEqual(chorusPreview.sectionLabel, "Chorus")

        let verseTwoPreview = hymn.searchLyricPreview(matching: "melodious songs")
        XCTAssertEqual(verseTwoPreview.lines, [
            "We shall sing on that beautiful shore",
            "The melodious songs of the blest,"
        ])
        XCTAssertEqual(verseTwoPreview.sectionLabel, "v. 2")
    }

    @MainActor
    func test_reviewPromptManager_requiresFiveDistinctHymnsAcrossTwoActiveDays() {
        let suiteName = "ReviewPromptManagerTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        var currentDate = Date(timeIntervalSince1970: 1_800_000_000)
        let sut = ReviewPromptManager(
            defaults: defaults,
            currentVersion: "3.6.0",
            isUITesting: false,
            calendar: Calendar(identifier: .gregorian),
            logAnalytics: false,
            now: { currentDate }
        )

        let repeatedID = UUID()
        sut.recordHymnOpened(hymnID: repeatedID)
        sut.recordHymnOpened(hymnID: repeatedID) // consecutive duplicate ignored
        XCTAssertEqual(sut.hymnsReadCount, 1)

        for _ in 0..<4 {
            sut.recordHymnOpened(hymnID: UUID())
        }
        XCTAssertEqual(sut.hymnsReadCount, 5)
        XCTAssertEqual(sut.activeDays.count, 1)
        // Still only 1 active day -> must not prompt
        XCTAssertFalse(sut.evaluateImmediate(trigger: .hymnReadComplete, isAudioPlaying: false))
        XCTAssertEqual(sut.requestToken, 0)

        // Advance to next calendar day
        currentDate.addTimeInterval(24 * 60 * 60)
        sut.recordActiveDay()
        XCTAssertEqual(sut.activeDays.count, 2)

        XCTAssertTrue(sut.evaluateImmediate(trigger: .hymnReadComplete, isAudioPlaying: false))
        XCTAssertEqual(sut.requestToken, 1)
    }

    @MainActor
    func test_reviewPromptManager_suppressesWhenAudioPlayingOrUITesting() {
        let suiteName = "ReviewPromptManagerTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        var currentDate = Date(timeIntervalSince1970: 1_800_000_000)
        let sut = ReviewPromptManager(
            defaults: defaults,
            currentVersion: "3.6.0",
            isUITesting: false,
            calendar: Calendar(identifier: .gregorian),
            logAnalytics: false,
            now: { currentDate }
        )

        for _ in 0..<5 {
            sut.recordHymnOpened(hymnID: UUID())
        }
        currentDate.addTimeInterval(24 * 60 * 60)
        sut.recordActiveDay()

        // Audio playing -> suppressed
        XCTAssertFalse(sut.evaluateImmediate(trigger: .presentationCompleted, isAudioPlaying: true))
        XCTAssertEqual(sut.requestToken, 0)

        // UI testing flag -> suppressed
        let uiTestingSUT = ReviewPromptManager(
            defaults: defaults,
            currentVersion: "3.6.0",
            isUITesting: true,
            calendar: Calendar(identifier: .gregorian),
            logAnalytics: false,
            now: { currentDate }
        )
        XCTAssertFalse(uiTestingSUT.evaluateImmediate(trigger: .addedToCollection, isAudioPlaying: false))
        XCTAssertEqual(uiTestingSUT.requestToken, 0)
    }

    @MainActor
    func test_reviewPromptManager_enforcesOncePerVersionAndNinetyDayCooldown() {
        let suiteName = "ReviewPromptManagerTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        var currentDate = Date(timeIntervalSince1970: 1_800_000_000)
        let sutV360 = ReviewPromptManager(
            defaults: defaults,
            currentVersion: "3.6.0",
            isUITesting: false,
            calendar: Calendar(identifier: .gregorian),
            logAnalytics: false,
            now: { currentDate }
        )

        for _ in 0..<5 {
            sutV360.recordHymnOpened(hymnID: UUID())
        }
        currentDate.addTimeInterval(24 * 60 * 60)
        sutV360.recordActiveDay()

        XCTAssertTrue(sutV360.evaluateImmediate(trigger: .addedToCollection, isAudioPlaying: false))
        // Second attempt on same version (even 100 days later) -> suppressed
        currentDate.addTimeInterval(100 * 24 * 60 * 60)
        XCTAssertFalse(sutV360.evaluateImmediate(trigger: .hymnReadComplete, isAudioPlaying: false))

        // Reset timestamp to 30 days ago and upgrade to 3.7.0 -> suppressed by 90-day cooldown
        let promptTime = currentDate
        defaults.set(promptTime.timeIntervalSince1970, forKey: ReviewPromptManager.Keys.lastPromptedTimestamp)
        currentDate = promptTime.addingTimeInterval(30 * 24 * 60 * 60)

        let sutV370 = ReviewPromptManager(
            defaults: defaults,
            currentVersion: "3.7.0",
            isUITesting: false,
            calendar: Calendar(identifier: .gregorian),
            logAnalytics: false,
            now: { currentDate }
        )
        XCTAssertFalse(sutV370.evaluateImmediate(trigger: .presentationCompleted, isAudioPlaying: false))

        // After 91 days on 3.7.0 -> allowed again
        currentDate = promptTime.addingTimeInterval(91 * 24 * 60 * 60)
        XCTAssertTrue(sutV370.evaluateImmediate(trigger: .presentationCompleted, isAudioPlaying: false))
    }

    func test_hymnCardPreviewContent_buildsChorusAndMultiVersePreviews() {
        let chorusHymn = StoreHymn(
            id: UUID(),
            title: "Sweet By And By",
            lyrics: [
                StoreLyric(type: "verse", index: 1, lines: ["Line 1", "Line 2"]),
                StoreLyric(type: "refrain", index: nil, lines: ["Chorus 1", "Chorus 2"]),
                StoreLyric(type: "verse", index: 2, lines: ["Verse 2 Line 1"]),
                StoreLyric(type: "verse", index: 3, lines: ["Verse 3 Line 1"])
            ],
            book: "english",
            number: 428,
            titleEnglish: "By and by, sweet",
            hymnalReferences: "CIS 23"
        )

        let chorusPreview = HymnCardPreviewContent(hymn: chorusHymn)
        XCTAssertEqual(chorusPreview.primaryVerse?.number, 1)
        XCTAssertEqual(chorusPreview.refrainLines, ["Chorus 1", "Chorus 2"])
        XCTAssertNil(chorusPreview.secondaryVerse)
        XCTAssertEqual(chorusPreview.totalVerseCount, 3)
        XCTAssertEqual(chorusPreview.remainingVerseCount, 2)
        XCTAssertEqual(chorusPreview.stanzaRangeLabel, "v. 1–3")
        XCTAssertEqual(chorusPreview.subtitle, "By and by, sweet · CIS 23")

        let versesOnlyHymn = StoreHymn(
            id: UUID(),
            title: "Praise to the Lord",
            lyrics: [
                StoreLyric(type: "verse", index: 1, lines: ["V1 L1", "V1 L2"]),
                StoreLyric(type: "verse", index: 2, lines: ["V2 L1", "V2 L2"]),
                StoreLyric(type: "verse", index: 3, lines: ["V3 L1", "V3 L2"])
            ],
            book: "sdah",
            number: 1,
            titleEnglish: nil,
            hymnalReferences: nil
        )

        let versesOnlyPreview = HymnCardPreviewContent(hymn: versesOnlyHymn)
        XCTAssertEqual(versesOnlyPreview.primaryVerse?.number, 1)
        XCTAssertNil(versesOnlyPreview.refrainLines)
        XCTAssertEqual(versesOnlyPreview.secondaryVerse?.number, 2)
        XCTAssertEqual(versesOnlyPreview.remainingVerseCount, 1)
        XCTAssertEqual(versesOnlyPreview.stanzaRangeLabel, "v. 1–3")
        XCTAssertNil(versesOnlyPreview.subtitle)
    }
    
    // MARK: - Private
    
    private func makeSUT(file: StaticString = #file, line: UInt = #line) -> (sut: CISAppViewModel, store: StoreSpy) {
        let store = StoreSpy()
        let sut = CISAppViewModel(store: store)
        store.onStoreLoaded?()
        trackForMemoryLeaks(store, file: file, line: line)
        trackForMemoryLeaks(sut, file: file, line: line)
        return (sut, store)
    }
}
