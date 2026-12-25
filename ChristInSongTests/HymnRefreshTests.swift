//
//  HymnRefreshTests.swift
//  ChristInSongTests
//
//  Created by Tinashe Mzondiwa on 2026-12-25.
//

import CoreData
import XCTest
@testable import ChristInSong

@MainActor
final class HymnRefreshTests: XCTestCase {

    private struct StoredHymn {
        let hymn: StoreHymn
        let revision: Int?
        let isFromAPI: Bool
    }

    private var directory: URL!
    private var defaults: UserDefaults!
    private var suiteName: String!
    private var stores: [CISCoreDataStore] = []

    private var storeURL: URL { directory.appendingPathComponent("Main.sqlite") }

    override func setUp() async throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        suiteName = "HymnRefreshTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suiteName)
        try FileManager.default.removeItem(at: directory)
    }

    // MARK: - What gets written

    func test_update_followsTheAndroidRules() async throws {
        let store = await makeStore()

        // Bundled with revision 1.
        var stored = try storedHymn(1, in: "english", store)
        XCTAssertEqual(stored.revision, 1)
        XCTAssertFalse(stored.isFromAPI)
        let original = stored.hymn

        // Identical: nothing is written.
        _ = await store.updateHymn(book: "english", number: 1, with: content(like: original, revision: 1))
        stored = try storedHymn(1, in: "english", store)
        XCTAssertFalse(stored.isFromAPI)

        // Same text, higher revision.
        _ = await store.updateHymn(book: "english", number: 1, with: content(like: original, revision: 5))
        stored = try storedHymn(1, in: "english", store)
        XCTAssertEqual(stored.revision, 5)
        XCTAssertTrue(stored.isFromAPI)

        // Same revision, different text.
        var returned = await store.updateHymn(book: "english", number: 1, with: content(line: "Same revision", revision: 5))
        XCTAssertEqual(returned?.lyrics.first?.lines, ["Same revision"])

        // Lower revision, different text: the API still wins.
        returned = await store.updateHymn(book: "english", number: 1, with: content(line: "Lower revision", revision: 2))
        stored = try storedHymn(1, in: "english", store)
        XCTAssertEqual(returned?.lyrics.first?.lines, ["Lower revision"])
        XCTAssertEqual(stored.hymn.lyrics.first?.lines, ["Lower revision"])
        XCTAssertEqual(stored.revision, 2)
        XCTAssertEqual(stored.hymn.id, original.id)
    }

    func test_update_alwaysOverwritesAHymnWithoutARevision() async throws {
        let store = await makeStore()
        let before = try storedHymn(1, in: "tonga", store)
        XCTAssertNil(before.revision)

        _ = await store.updateHymn(book: "tonga", number: 1, with: content(like: before.hymn, revision: 0))

        let after = try storedHymn(1, in: "tonga", store)
        XCTAssertEqual(after.revision, 0)
        XCTAssertTrue(after.isFromAPI)
    }

    func test_update_neverAddsAHymn() async {
        let store = await makeStore()
        let count = store.countOfHymns(in: "english")

        let result = await store.updateHymn(book: "english", number: 9999, with: content(line: "New", revision: 1))

        XCTAssertNil(result)
        XCTAssertEqual(store.countOfHymns(in: "english"), count)
    }

    func test_update_ignoresContentWithoutLyrics() async throws {
        let store = await makeStore()

        // Tonga's hymns have no revision, which would otherwise always be overwritten.
        for book in ["english", "tonga"] {
            let original = try storedHymn(1, in: book, store)

            for lyrics in [[], [StoreLyric(type: "verse", index: 1, lines: [])]] {
                let returned = await store.updateHymn(book: book, number: 1, with: HymnContent(title: "New", lyrics: lyrics, revision: 9))

                XCTAssertEqual(returned, original.hymn)
                let stored = try storedHymn(1, in: book, store)
                XCTAssertEqual(stored.hymn, original.hymn)
                XCTAssertEqual(stored.revision, original.revision)
                XCTAssertFalse(stored.isFromAPI)
            }
        }
    }

    func test_update_keepsCollections_evenWhenEditedAtTheSameTime() async throws {
        let store = await makeStore()
        store.createCollection(with: "Favourites", and: nil)
        let hymn = try storedHymn(3, in: "english", store).hymn
        var collection = try XCTUnwrap(store.retrieveAllCollections().first)

        async let update = store.updateHymn(book: "english", number: 3, with: content(line: "Updated", revision: 9))
        store.toggle(hymn: hymn, in: collection)
        _ = await update

        collection = try XCTUnwrap(store.retrieveAllCollections().first)
        XCTAssertEqual(collection.hymns?.map(\.id), [hymn.id])
        let saved = await makeStore()
        XCTAssertEqual(saved.retrieveAllCollections().first?.hymns?.first?.lyrics.first?.lines, ["Updated"])
    }

    // MARK: - App updates

    func test_reimport_keepsAPICopies_unlessTheBundleHasALaterRevision() async throws {
        let store = await makeStore()
        _ = await store.updateHymn(book: "english", number: 1, with: content(line: "From the API", revision: 1))
        _ = await store.updateHymn(book: "english", number: 2, with: content(line: "Outdated API copy", revision: 0))
        _ = await store.updateHymn(book: "tonga", number: 1, with: content(line: "No revision", revision: 0))
        let bundled = try storedHymn(3, in: "english", store).hymn

        // Without the saved signature, the store imports the bundled hymns again.
        defaults.removePersistentDomain(forName: suiteName)
        let updated = await makeStore()

        XCTAssertEqual(try storedHymn(1, in: "english", updated).hymn.lyrics.first?.lines, ["From the API"])
        XCTAssertEqual(try storedHymn(1, in: "tonga", updated).hymn.lyrics.first?.lines, ["No revision"])
        XCTAssertEqual(try storedHymn(3, in: "english", updated).hymn, bundled)

        let replaced = try storedHymn(2, in: "english", updated)
        XCTAssertNotEqual(replaced.hymn.lyrics.first?.lines, ["Outdated API copy"])
        XCTAssertFalse(replaced.isFromAPI)
    }

    func test_migration_keepsHymnsAndCollectionsFromThePreviousModel() async throws {
        let hymnID = UUID()
        try createStoreWithPreviousModel(hymnID: hymnID)

        let store = await makeStore()

        let collection = try XCTUnwrap(store.retrieveAllCollections().first)
        XCTAssertEqual(collection.title, "Favourites")
        XCTAssertEqual(collection.hymns?.map(\.id), [hymnID])
        let hymn = try storedHymn(1, in: "english", store)
        XCTAssertEqual(hymn.hymn.id, hymnID)
        XCTAssertEqual(hymn.revision, 1)
    }

    // MARK: - Fetching

    func test_content_decodesOptionalFields() throws {
        let full = try decode("""
        {"index":"001","number":1,"title":"Title","title_english":" English ","hymnal_references":"  ",
         "lyrics":[{"type":"refrain","lines":["One"]},{"type":"verse","index":1}],"revision":3}
        """)
        XCTAssertEqual(full.titleEnglish, "English")
        XCTAssertNil(full.hymnalReferences)
        XCTAssertEqual(full.lyrics, [StoreLyric(type: "refrain", lines: ["One"]), StoreLyric(type: "verse", index: 1, lines: [])])
        XCTAssertEqual(full.revision, 3)

        XCTAssertEqual(try decode(#"{"number":1,"title":"Title"}"#), HymnContent(title: "Title", lyrics: []))
    }

    func test_service_requestsTheHymnAndIgnoresUnusableResponses() async {
        let valid = #"{"number":244,"title":"Title","lyrics":[],"revision":1}"#
        let hymn = await fetch { url in
            XCTAssertEqual(url.absoluteString, "https://api.christinsong.app/sdah/244/content.json")
            return (200, valid)
        }
        XCTAssertEqual(hymn?.title, "Title")

        let missing = await fetch { _ in (404, valid) }
        XCTAssertNil(missing)
        let malformed = await fetch { _ in (200, "<html>") }
        XCTAssertNil(malformed)
        let offline = await fetch { _ in throw URLError(.notConnectedToInternet) }
        XCTAssertNil(offline)
    }

    // MARK: - View model

    func test_refreshHymn_doesNotFetchWhenTheFlagIsOff() async {
        let service = ContentServiceStub(content: content(line: "New", revision: 2))
        let store = StoreSpy()
        let sut = CISAppViewModel(store: store, contentService: service, isLyricsRefreshEnabled: { false })

        let result = await sut.refreshHymn(.hymn())

        XCTAssertNil(result)
        XCTAssertEqual(service.requests, [])
        XCTAssertTrue(store.updates.isEmpty)
    }

    func test_refreshHymn_leavesTheStoreAloneWhenFetchingFails() async {
        let store = StoreSpy()
        let sut = CISAppViewModel(store: store, contentService: ContentServiceStub(content: nil), isLyricsRefreshEnabled: { true })

        let result = await sut.refreshHymn(.hymn())

        XCTAssertNil(result)
        XCTAssertTrue(store.updates.isEmpty)
    }

    func test_refreshHymn_updatesListsAndCollectionsInPlace() async {
        let first = StoreHymn.hymn(number: 1), second = StoreHymn.hymn(number: 2), third = StoreHymn.hymn(number: 3)
        let latest = StoreHymn(
            id: second.id, title: "Corrected", lyrics: second.lyrics, book: second.book,
            number: 2, titleEnglish: nil, hymnalReferences: nil
        )
        let store = StoreSpy()
        store.populateAllHymns(with: [first, second, third])
        store.updatedHymn = latest
        let service = ContentServiceStub(content: content(line: "New", revision: 2))
        let sut = CISAppViewModel(store: store, contentService: service, isLyricsRefreshEnabled: { true })
        _ = sut.fetchHymns(from: .defaultBookKey)
        sut.hymnsFromSelectedBook = [third, second, first]
        sut.allCollections = [StoreCollection(id: UUID(), title: "Favourites", dateCreated: .now, hymns: [second, first])]

        let result = await sut.refreshHymn(second)

        XCTAssertEqual(result, latest)
        XCTAssertEqual(service.requests, ["english/2"])
        XCTAssertEqual(sut.hymnsFromSelectedBook, [third, latest, first])
        XCTAssertEqual(sut.allCollections.first?.hymns, [latest, first])
        XCTAssertEqual(sut.fetchHymns(from: .defaultBookKey), [first, latest, third])
    }

    // MARK: - Helpers

    private func makeStore() async -> CISCoreDataStore {
        let store = CISCoreDataStore(storeURL: storeURL, defaults: defaults)
        await withCheckedContinuation { continuation in
            store.onStoreLoaded = { continuation.resume() }
        }
        stores.append(store)
        return store
    }

    /// Reads from disk, so it can't pass on unsaved changes.
    private func storedHymn(_ number: Int, in book: String, _ store: CISCoreDataStore) throws -> StoredHymn {
        let id = try XCTUnwrap(store.retrieveHymns(from: book)?.first { $0.number == number }?.id)
        let hymn = try XCTUnwrap(store.retrieveHymn(with: id))
        hymn.managedObjectContext?.refresh(hymn, mergeChanges: false)
        return StoredHymn(hymn: hymn.toStoreHymn(), revision: hymn.revision?.intValue, isFromAPI: hymn.isFromAPI)
    }

    private func content(like hymn: StoreHymn, revision: Int) -> HymnContent {
        HymnContent(
            title: hymn.title,
            titleEnglish: hymn.titleEnglish,
            hymnalReferences: hymn.hymnalReferences,
            lyrics: hymn.lyrics,
            revision: revision
        )
    }

    private func content(line: String, revision: Int) -> HymnContent {
        HymnContent(title: "Title", lyrics: [StoreLyric(type: "verse", index: 1, lines: [line])], revision: revision)
    }

    private func decode(_ json: String) throws -> HymnContent {
        try JSONDecoder().decode(HymnContent.self, from: Data(json.utf8))
    }

    private func createStoreWithPreviousModel(hymnID: UUID) throws {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "Main", withExtension: "mom", subdirectory: "Main.momd"))
        let model = try XCTUnwrap(NSManagedObjectModel(contentsOf: url))
        // Plain objects, because `Hymn` has properties this version lacks.
        model.entities.forEach { $0.managedObjectClassName = "NSManagedObject" }
        XCTAssertNil(model.entitiesByName["Hymn"]?.attributesByName["revision"])

        let coordinator = NSPersistentStoreCoordinator(managedObjectModel: model)
        let persistentStore = try coordinator.addPersistentStore(ofType: NSSQLiteStoreType, configurationName: nil, at: storeURL)
        let context = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType)
        context.persistentStoreCoordinator = coordinator

        let hymn = NSEntityDescription.insertNewObject(forEntityName: "Hymn", into: context)
        hymn.setValuesForKeys(["id": hymnID, "book": "english", "number": 1, "title": "Old", "content": "[]"])
        let collection = NSEntityDescription.insertNewObject(forEntityName: "Collection", into: context)
        collection.setValuesForKeys(["id": UUID(), "title": "Favourites", "created": Date(), "hymns": NSSet(object: hymn)])
        try context.save()
        try coordinator.remove(persistentStore)
    }

    private func fetch(_ respond: @escaping (URL) throws -> (Int, String)) async -> HymnContent? {
        ContentURLProtocol.respond = respond
        defer { ContentURLProtocol.respond = nil }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [ContentURLProtocol.self]
        return await HymnContentService(session: URLSession(configuration: configuration)).fetchContent(book: "sdah", number: 244)
    }
}

private final class ContentServiceStub: HymnContentFetching, @unchecked Sendable {
    private let content: HymnContent?
    private(set) var requests: [String] = []

    init(content: HymnContent?) {
        self.content = content
    }

    func fetchContent(book: String, number: Int) async -> HymnContent? {
        requests.append("\(book)/\(number)")
        return content
    }
}

private final class ContentURLProtocol: URLProtocol {
    nonisolated(unsafe) static var respond: ((URL) throws -> (Int, String))?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        do {
            guard let respond = Self.respond, let url = request.url else { throw URLError(.badURL) }
            let (status, body) = try respond(url)
            let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: Data(body.utf8))
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}
