//
//  HymnContentService.swift
//  ChristInSong
//
//  Created by Tinashe Mzondiwa on 2026-12-25.
//

import Foundation

protocol HymnContentFetching: Sendable {
    /// Returns `nil` when offline, or when the response can't be used.
    func fetchContent(book: String, number: Int) async -> HymnContent?
}

struct HymnContentService: HymnContentFetching {
    private static let baseURL = URL(string: "https://api.christinsong.app")!

    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetchContent(book: String, number: Int) async -> HymnContent? {
        let url = Self.baseURL
            .appendingPathComponent(book)
            .appendingPathComponent("\(number)")
            .appendingPathComponent("content.json")

        var request = URLRequest(url: url)
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        do {
            let (data, response) = try await session.data(for: request)
            guard let response = response as? HTTPURLResponse,
                  (200...299).contains(response.statusCode) else { return nil }
            return try JSONDecoder().decode(HymnContent.self, from: data)
        } catch {
            #if DEBUG
            print("HymnContentService failed for \(book) #\(number): \(error.localizedDescription)")
            #endif
            return nil
        }
    }
}
