//
//  TVStyle.swift
//  tvOS
//

import SwiftUI

enum TVStyle {
    // Sizing constants for 10-foot viewing experience
    static let horizontalPadding: CGFloat = 80
    static let verticalPadding: CGFloat = 40
    static let cardCornerRadius: CGFloat = 18
    static let pillCornerRadius: CGFloat = 12
    
    // Ambient Worship Colors
    static let accent = Color.white
    static let accentGold = Color.white
    static let deepBackground = Color(red: 10/255, green: 14/255, blue: 24/255)
    static let cardBackground = Color.white.opacity(0.06)
    static let cardBorder = Color.white.opacity(0.12)
    static let chorusBackground = Color.white.opacity(0.12)
    static let chorusBorder = Color.white.opacity(0.30)
    
    // Typography helpers using project's EB Garamond or system serif/rounded fonts
    static func titleFont(size: CGFloat = 48) -> Font {
        AppTypeface.garamond.font(size: Double(size), weight: .bold)
    }
    
    static func verseFont(size: CGFloat = 38) -> Font {
        AppTypeface.garamond.font(size: Double(size), weight: .regular)
    }
    
    static func chorusFont(size: CGFloat = 38) -> Font {
        AppTypeface.garamond.font(size: Double(size), weight: .regular, italic: true)
    }
    
    static func uiFont(size: CGFloat = 24, weight: Font.Weight = .medium) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}

// MARK: - Ambient Background Themes (Shared via WorshipTheme)
typealias TVTheme = WorshipTheme
typealias TVAmbientBackground = AmbientWorshipBackground

// MARK: - Dynamic Greeting Helper
enum TVGreetingHelper {
    static func greeting(date: Date = Date()) -> String {
        let calendar = Calendar.current
        let weekday = calendar.component(.weekday, from: date) // 1=Sun, 6=Fri, 7=Sat
        let hour = calendar.component(.hour, from: date)
        
        // Sabbath: Friday 5:00 PM (17:00) through Saturday 5:00 PM (16:59)
        if (weekday == 6 && hour >= 17) || (weekday == 7 && hour < 17) {
            return NSLocalizedString("Home.Greeting.Sabbath", value: "Happy Sabbath!", comment: "")
        }
        
        switch hour {
        case 4..<12:
            return NSLocalizedString("Home.Greeting.Morning", value: "Good morning!", comment: "")
        case 12..<17:
            return NSLocalizedString("Home.Greeting.Afternoon", value: "Good afternoon!", comment: "")
        default:
            return NSLocalizedString("Home.Greeting.Evening", value: "Good evening!", comment: "")
        }
    }
}

// MARK: - Recents Manager
struct TVRecentItem: Codable, Identifiable, Equatable {
    var id: UUID { hymnId }
    let hymnId: UUID
    let bookKey: String
    let hymnNumber: Int
    let title: String
    let viewedAt: Date
}

@MainActor
final class TVRecentsManager: ObservableObject {
    static let shared = TVRecentsManager()
    
    @Published private(set) var recents: [TVRecentItem] = []
    
    private let userDefaultsKey = "cis.tv.recent_hymns"
    private let maxItems = 10
    
    init() {
        load()
    }
    
    func reload() {
        load()
    }
    
    func record(hymn: StoreHymn, bookKey: String) {
        var items = recents.filter { $0.hymnId != hymn.id }
        let newItem = TVRecentItem(
            hymnId: hymn.id,
            bookKey: bookKey,
            hymnNumber: hymn.number,
            title: hymn.title,
            viewedAt: Date()
        )
        items.insert(newItem, at: 0)
        recents = Array(items.prefix(maxItems))
        save()
    }
    
    private func load() {
        guard let data = UserDefaults.standard.data(forKey: userDefaultsKey),
              let decoded = try? JSONDecoder().decode([TVRecentItem].self, from: data) else {
            recents = []
            return
        }
        recents = Array(decoded.prefix(maxItems))
    }
    
    private func save() {
        if let data = try? JSONEncoder().encode(recents) {
            UserDefaults.standard.set(data, forKey: userDefaultsKey)
        }
    }
}

// MARK: - Recent Hymnals Manager
@MainActor
final class TVRecentHymnalsManager: ObservableObject {
    static let shared = TVRecentHymnalsManager()
    
    @Published private(set) var recentKeys: [String] = []
    private let userDefaultsKey = "cis.tv.recent_hymnals"
    private let legacyPinnedKey = "cis.tv.pinned_hymnals"
    private let maxItems = 10
    
    init() {
        load()
    }
    
    func reload() {
        load()
    }
    
    func record(bookKey: String) {
        var current = recentKeys.filter { $0 != bookKey }
        current.insert(bookKey, at: 0)
        recentKeys = Array(current.prefix(maxItems))
        save()
    }
    
    func recentBooks(from books: [StoreBook]) -> [StoreBook] {
        recentKeys.compactMap { key in books.first(where: { $0.key == key }) }
    }
    
    func sortedBooks(_ books: [StoreBook]) -> [StoreBook] {
        let recents = recentBooks(from: books)
        let remaining = books.filter { !recentKeys.contains($0.key) }
        return recents + remaining
    }
    
    private func load() {
        var loaded = UserDefaults.standard.stringArray(forKey: userDefaultsKey) ?? []
        if loaded.isEmpty {
            let legacy = UserDefaults.standard.stringArray(forKey: legacyPinnedKey) ?? []
            if !legacy.isEmpty {
                loaded = legacy
                UserDefaults.standard.set(loaded, forKey: userDefaultsKey)
            }
        }
        recentKeys = Array(loaded.prefix(maxItems))
    }
    
    private func save() {
        UserDefaults.standard.set(recentKeys, forKey: userDefaultsKey)
    }
}



