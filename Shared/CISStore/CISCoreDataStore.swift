//
//  CISCoreDataStore.swift
//  iOS
//
//  Created by George Nyakundi on 10/03/2023.
//

import Foundation
import CoreData

final class CISCoreDataStore: Store {
   
    var onStoreLoaded: (() -> Void)?
    private let container: NSPersistentContainer
    private let defaults: UserDefaults
    
    /// Shared so that entity lookups stay unambiguous when there is more than one store, as in tests.
    private static let model: NSManagedObjectModel = {
        guard let url = Bundle.main.url(forResource: .CISStore, withExtension: "momd"),
              let model = NSManagedObjectModel(contentsOf: url) else {
            fatalError("The Core Data model is missing from the app")
        }
        return model
    }()
    
    private static let contentVersionKey = "CISCoreDataStore_ContentVersion_v3"
    
    /// Computes a lightweight content signature from bundled hymnal resources.
    /// Changes automatically whenever submodules are pulled or hymnal files are updated/added.
    private static func currentContentSignature() -> String {
        let bundleVersion = (Bundle.main.infoDictionary?["CFBundleVersion"] as? String) ?? "1"
        let shortVersion = (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "1.0"
        
        var totalBytes = 0
        var totalModDate: Double = 0
        var jsonCount = 0
        
        let bundleUrl = Bundle.main.bundleURL
        let fm = FileManager.default
        if let enumerator = fm.enumerator(at: bundleUrl, includingPropertiesForKeys: [.fileSizeKey, .contentModificationDateKey], options: [.skipsHiddenFiles]) {
            for case let fileUrl as URL in enumerator {
                if fileUrl.pathExtension == "json" {
                    jsonCount += 1
                    if let values = try? fileUrl.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey]) {
                        totalBytes += values.fileSize ?? 0
                        totalModDate += values.contentModificationDate?.timeIntervalSince1970 ?? 0
                    }
                }
            }
        }
        
        return "\(shortVersion)_(\(bundleVersion))_\(jsonCount)_\(totalBytes)_\(Int64(totalModDate))"
    }
    
    /// - Parameter storeURL: overrides the default database location in tests
    init(storeURL: URL? = nil, defaults: UserDefaults = .standard) {
        self.defaults = defaults
        container = NSPersistentContainer(name: .CISStore, managedObjectModel: Self.model)
        if let description = container.persistentStoreDescriptions.first {
            description.shouldAddStoreAsynchronously = true
            if let storeURL { description.url = storeURL }
        }
        
        // Refreshed hymns are saved in the background while collections are edited here.
        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergePolicy.mergeByPropertyObjectTrump
        
        container.loadPersistentStores { [weak self] _, error in
            if let error = error {
                print("Error loading store: \(error.localizedDescription)")
                return
            }
            
            guard let self = self else { return }
            
            // Fast-path: If store was already initialized with current content signature, notify immediately
            let activeSignature = Self.currentContentSignature()
            let storedVersion = self.defaults.string(forKey: Self.contentVersionKey)
            if storedVersion == activeSignature {
                DispatchQueue.main.async {
                    self.onStoreLoaded?()
                }
                return
            }
            
            self.container.performBackgroundTask { context in
                // Ingest bundled hymnal content
                do {
                    try self.initializeStore(context: context)
                    self.defaults.set(activeSignature, forKey: Self.contentVersionKey)
                } catch {
                    print("Error: Initialization \(error.localizedDescription)")
                }
                
                DispatchQueue.main.async {
                    self.onStoreLoaded?()
                }
            }
        }
    }
    
    
    /// Retrieves Books from the config.json file
    /// - Returns: An array of StoreBooks
    func retrieveAllBooks() -> [StoreBook] {
        var books: [StoreBook] = []
        
        let fileLoader = FileLoader<[LocalBook]>(fromFile: "config")
        
        fileLoader.load {[weak self] result in
            switch result {
            case let .success(booksFromFile):
                books = booksFromFile.map { $0.toStoreBook(self?.getSelectedBookKey()) }
            default:
                print("We couldn't fetch the books")
            }
        }
        
        return books
    }
    
    /// Retrieve Hymns from a book
    /// - Parameter book: key of the book
    /// - Returns: An optional array of hymns
    func retrieveHymns(from book: String) -> [StoreHymn]? {
        var foundHymns: [StoreHymn] = []
        let request = NSFetchRequest<Hymn>(entityName: .Hymn)
        let predicate = NSPredicate(format: "book == %@", book)
        let titleSortDescriptor = NSSortDescriptor(key: .title, ascending: true)
        request.predicate = predicate
        request.sortDescriptors = [titleSortDescriptor]
        
        do {
            let fetchedHymns = try container.viewContext.fetch(request)
            foundHymns = fetchedHymns.map { $0.toStoreHymn() }.sorted(by: {$0.number < $1.number})
        } catch {
            //TODO: - Better handle the error
             print("Error: Fetching hymns failed\(error.localizedDescription)")
        }
        
        return foundHymns
    }
    
    /// Retrieve count of hymns for a book directly from SQLite without loading entity objects
    /// - Parameter book: key of the book
    /// - Returns: count of hymns
    func countOfHymns(in book: String) -> Int {
        let request = NSFetchRequest<Hymn>(entityName: .Hymn)
        request.predicate = NSPredicate(format: "book == %@", book)
        do {
            return try container.viewContext.count(for: request)
        } catch {
            return 0
        }
    }
    
    
    /// Sets the selected book
    /// - Parameter bookName: Name of the book
    func setSelectedBook(to bookName: String) {
        defaults.set(bookName, forKey: .selectedBook)
    }
    
    func retrieveSelectedBook() -> String? {
        defaults.string(forKey: .selectedBook)
    }
    
    func retrieveAllCollections() -> [StoreCollection] {
        var collections: [StoreCollection] = []
        
        let request = NSFetchRequest<Collection>(entityName: .Collection)
        let titleSortDescriptor = NSSortDescriptor(key: .title, ascending: true)
        request.sortDescriptors = [titleSortDescriptor]
        
        do  {
            let fetchedCollections = try container.viewContext.fetch(request)
            collections = fetchedCollections.map { $0.toStoreCollection() }
        } catch {
            //TODO: - Better handle the error
            print("Error: Fetching Collections failed\(error.localizedDescription)")
        }
        
        return collections
    }
    
    
    func createCollection(with title: String, and about: String?) {
        let collection = Collection(context: container.viewContext)
        collection.id = UUID()
        collection.title = title
        
        collection.about = about
        collection.created = .now
        
        do {
            try save()
        } catch {
            //TODO: Better handle any save errors
        }
    }
    
    func removeCollection(with id: UUID) {
        if let res = retrieveCollection(with: id) {
            container.viewContext.delete(res)
        }
        
        do {
            try save()
        } catch {
            //TODO: - Better handle the error
            print("Error: Couldn't delete the collection")
        }
    }
    
    func retrieveHymn(with id: UUID) -> Hymn? {
        let req = NSFetchRequest<Hymn>(entityName: .Hymn)
        let predicate = NSPredicate(format: "id == %@", id as CVarArg)
        req.predicate = predicate
        req.fetchLimit = 1
        
        return try? container.viewContext.fetch(req).first
    }
    
    func retrieveCollection(with id: UUID) -> Collection? {
        let req = NSFetchRequest<Collection>(entityName: .Collection)
        let predicate = NSPredicate(format: "id == %@", id as CVarArg)
        req.predicate = predicate
        req.fetchLimit = 1
        
        return try? container.viewContext.fetch(req).first
    }
    
    func toggle(hymn: StoreHymn,in collection: StoreCollection) {
        
        let fetchedCollection = retrieveCollection(with: collection.id)
        let fetchedHymn = retrieveHymn(with: hymn.id)
        guard let fetchedHymn ,
                let fetchedCollection  else { return }
        
        if fetchedCollection.allHymns.contains(fetchedHymn) {
            fetchedCollection.removeFromHymns(fetchedHymn)
            fetchedHymn.removeFromCollection(fetchedCollection)
        } else {
            fetchedCollection.addToHymns(fetchedHymn)
            fetchedHymn.addToCollection(fetchedCollection)
        }
        
        do {
            try save()
        } catch {
            // TODO: - Better handle any saving error
            print("Error: Unable to toggle hymn in collection")
        }
        
    }
    
    private func getSelectedBookKey() -> String {
        defaults.string(forKey: .selectedBook) ?? LocaleDefaultBookResolver.defaultBookKey()
    }
    
    func removeHymn(with id: UUID, from collectionID: UUID) {
        if let collection = retrieveCollection(with: collectionID) {
            if let hymn = retrieveHymn(with: id) {
                collection.removeFromHymns(hymn)
                do  {
                    try save()
                } catch {}
            }
        }
    }
    
    func updateHymn(book: String, number: Int, with content: HymnContent) async -> StoreHymn? {
        await container.performBackgroundTask { context in
            context.mergePolicy = NSMergePolicy.mergeByPropertyObjectTrump
            
            let request = NSFetchRequest<Hymn>(entityName: .Hymn)
            request.predicate = NSPredicate(format: "book == %@ AND number == %d", book, number)
            request.fetchLimit = 1
            guard let hymn = try? context.fetch(request).first else { return nil }
            
            let stored = hymn.toStoreHymn()
            guard Self.shouldApply(content, to: stored, revision: hymn.revision?.intValue) else {
                return stored
            }
            
            do {
                hymn.content = try Self.encode(content.lyrics)
                hymn.title = content.title
                hymn.titleEnglish = content.titleEnglish
                hymn.hymnalReferences = content.hymnalReferences
                hymn.revision = content.revision as NSNumber
                hymn.isFromAPI = true
                try context.save()
                return hymn.toStoreHymn()
            } catch {
                print("Error: Updating \(book) #\(number) failed \(error.localizedDescription)")
                return stored
            }
        }
    }
    
    /// The content API is authoritative, so any difference counts, even with a lower revision.
    /// A response without any words is never applied.
    private static func shouldApply(_ content: HymnContent, to stored: StoreHymn, revision: Int?) -> Bool {
        guard content.lyrics.contains(where: { !$0.lines.isEmpty }) else { return false }
        guard let revision else { return true }
        return content.revision > revision
            || content.lyrics != stored.lyrics
            || content.title != stored.title
            || content.titleEnglish != stored.titleEnglish
            || content.hymnalReferences != stored.hymnalReferences
    }
    
    private static func encode(_ lyrics: [StoreLyric]) throws -> String {
        String(decoding: try JSONEncoder().encode(lyrics), as: UTF8.self)
    }
}

extension CISCoreDataStore {
    // MARK: - Private
    
    
    // MARK: - Private methods
    private func initializeStore(context: NSManagedObjectContext) throws {
        // Evaluate config extraction.
        try loadInitialContent(context: context)
    }
    
    private func loadInitialContent(context: NSManagedObjectContext) throws {
        let booksLoader = FileLoader<[LocalBook]>(fromFile: "config")
        var allBooksFromFile: [LocalBook] = []
        
        booksLoader.load { result in
            switch result {
            case let .success(books):
                allBooksFromFile = books
            case let .failure(error):
                //TODO: - Better handle the error
                print("Error \(error.localizedDescription)")
                return
            }
        }
        
        guard !allBooksFromFile.isEmpty else {
            //TODO: - Better handle the error
            print("Error: Ingesting books failed")
            return
        }
        
        // Prioritize active book so it is ready first
        let primaryKey = defaults.string(forKey: .selectedBook) ?? LocaleDefaultBookResolver.defaultBookKey()
        
        let prioritizedBooks = allBooksFromFile.sorted { book1, book2 in
            if book1.key == primaryKey { return true }
            if book2.key == primaryKey { return false }
            return false
        }
        
        for bookFromFile in prioritizedBooks {
            do {
                try upsertBook(with: bookFromFile.key, context: context)
            } catch {
                print("Failed to upsert book \(bookFromFile.key): \(error)")
            }
        }
    }
    
    private func upsertBook(with key: String, context: NSManagedObjectContext) throws {
        let fileLoader = FileLoader<[LocalHymn]>(fromFile: key)
        var hymnsFromfile: [LocalHymn] = []
        
        fileLoader.load { result in
            switch result {
            case let .success(hymns):
                hymnsFromfile = hymns
            case .failure:
                break
            }
        }
        
        guard !hymnsFromfile.isEmpty else {
            throw "No hymns found for book: \(key)"
        }
        
        // Grab pre-existing hymns to update without discarding their unique IDs and breaking user collections
        let request = NSFetchRequest<Hymn>(entityName: .Hymn)
        request.predicate = NSPredicate(format: "book == %@", key)
        let existingHymns = (try? context.fetch(request)) ?? []
        let existingHymnsDict = Dictionary(grouping: existingHymns, by: { $0.number })
        
        // Upsert
        for hymnFromFile in hymnsFromfile {
            let number = Int16(hymnFromFile.number)
            let hymn: Hymn
            
            // Re-use an existing matching number to preserve bindings, or create brand new one if appending/missing.
            if let existingList = existingHymnsDict[number], let existing = existingList.first {
                // Keep the API's copy unless this release bundles a later revision.
                if existing.isFromAPI, hymnFromFile.revision ?? 0 <= existing.revision?.intValue ?? 0 {
                    continue
                }
                hymn = existing
            } else {
                hymn = Hymn(context: context)
                hymn.id = UUID()
                hymn.book = key
                hymn.number = number
            }
            
            hymn.title = hymnFromFile.title
            hymn.titleEnglish = hymnFromFile.title_english
            hymn.hymnalReferences = hymnFromFile.hymnal_references
        
            hymn.revision = hymnFromFile.revision.map { $0 as NSNumber }
            hymn.isFromAPI = false
            
            if let lyrics = try? Self.encode(hymnFromFile.lyrics) {
                hymn.content = lyrics
            }
        }
        
        do {
            if context.hasChanges {
                try context.save()
            }
        } catch {
            print("Failure saving background context for upsert: \(error)")
        }
    }
    
    private func save() throws {
        do {
            try container.viewContext.save()
        } catch {
            print("Failure saving context: \(error)")
        }
    }
    
    // MARK: - Private properties
    private struct LocalBook: Decodable {
        let key: String
        let title: String
        let language: String
        let refrain_label: String?
        
        func toStoreBook(_ selectedBook: String?) -> StoreBook {
            if selectedBook != nil {
                return StoreBook(key: key, language: language, title: title, isSelected: key == selectedBook, refrainLabel: refrain_label)
            } else {
                return StoreBook(key: key, language: language, title: title, refrainLabel: refrain_label)
            }
        }
    }
    
    private struct LocalHymn: Decodable {
        let title: String
        let number: Int
        let title_english: String?
        let hymnal_references: String?
        let lyrics: [StoreLyric]
        let revision: Int?
    }
}


extension String {
    /// Store Name: CISStore
    static let CISStore = "Main"
    /// Key name: title
    static let title = "title"
    /// Key name: english
    static let english = "english"
    /// UserDefaults Key for selected Hymn Book
    static let selectedBook = "selectedBook"
    /// Default Selected Book
    static let defaultBook = "english"
}

enum LocaleDefaultBookResolver {
    static func defaultBookKey(
        preferredLanguages: [String] = Locale.preferredLanguages,
        isTVOS: Bool = {
            #if os(tvOS)
            return true
            #else
            return false
            #endif
        }()
    ) -> String {
        if let first = preferredLanguages.first?.lowercased() {
            let languageCode = first.split(whereSeparator: { $0 == "-" || $0 == "_" }).first.map(String.init) ?? first
            switch languageCode {
            case "fr":
                return "dg"
            case "es":
                return "es"
            case "pt":
                return "pt"
            default:
                break
            }
        }
        return isTVOS ? "sdah" : String.defaultBook
    }
}

extension String: @retroactive Error {}
extension String: @retroactive LocalizedError {}
