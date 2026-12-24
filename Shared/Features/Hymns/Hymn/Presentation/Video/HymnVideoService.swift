//
//  HymnVideoService.swift
//  ChristInSong
//

import Foundation

protocol HymnVideoFetching: Sendable {
    func fetchVideos(catalog: String, number: Int) async -> [HymnVideo]
}

actor HymnVideoService: HymnVideoFetching {
    static let shared = HymnVideoService()

    private static let contentAPIBaseURL = URL(string: "https://api.christinsong.app")!
    private static let youTubeVideosURL = URL(string: "https://www.googleapis.com/youtube/v3/videos")!

    private let session: URLSession
    private let apiKeyProvider: @Sendable () -> String
    private var cache: [String: [HymnVideo]] = [:]

    init(
        session: URLSession = .shared,
        apiKeyProvider: @escaping @Sendable () -> String = { HymnVideoService.defaultAPIKey() }
    ) {
        self.session = session
        self.apiKeyProvider = apiKeyProvider
    }

    nonisolated static func defaultAPIKey() -> String {
        guard let raw = Bundle.main.object(forInfoDictionaryKey: "GOOGLE_SERVICES_KEY") as? String else {
            return ""
        }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty || trimmed.hasPrefix("$(") || trimmed == "YOUR_KEY" {
            return ""
        }
        return trimmed
    }

    func clearCache() {
        cache.removeAll()
    }

    func fetchVideos(catalog: String, number: Int) async -> [HymnVideo] {
        let trimmedCatalog = catalog.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedCatalog.isEmpty, number > 0 else { return [] }

        let cacheKey = "\(trimmedCatalog):\(number)"
        if let cached = cache[cacheKey] {
            return cached
        }

        let endpointURL = Self.contentAPIBaseURL
            .appendingPathComponent(trimmedCatalog)
            .appendingPathComponent("\(number)")
            .appendingPathComponent("videos.json")

        var request = URLRequest(url: endpointURL)
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        do {
            let (data, response) = try await session.data(for: request)
            guard !Task.isCancelled else { return [] }

            guard let httpResponse = response as? HTTPURLResponse else {
                return []
            }

            if httpResponse.statusCode == 404 {
                cache[cacheKey] = []
                return []
            }

            guard (200...299).contains(httpResponse.statusCode) else {
                return []
            }

            let dtos = try JSONDecoder().decode([HymnVideoDTO].self, from: data)
                .filter { !$0.youtubeId.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

            if dtos.isEmpty {
                cache[cacheKey] = []
                return []
            }

            let videoIDs = dtos.map { $0.youtubeId.trimmingCharacters(in: .whitespacesAndNewlines) }
            let metadataByID = await fetchYouTubeMetadata(videoIDs: videoIDs)
            guard !Task.isCancelled else { return [] }

            let enriched: [HymnVideo] = dtos.map { dto in
                let cleanID = dto.youtubeId.trimmingCharacters(in: .whitespacesAndNewlines)
                let details = metadataByID[cleanID]
                let thumbString = details?.snippet?.thumbnails?["medium"]?.url
                    ?? details?.snippet?.thumbnails?["high"]?.url
                    ?? details?.snippet?.thumbnails?["default"]?.url

                return HymnVideo(
                    youtubeId: cleanID,
                    url: dto.url,
                    title: details?.snippet?.title,
                    channelTitle: details?.snippet?.channelTitle,
                    duration: details?.contentDetails?.duration,
                    thumbnailURL: thumbString.flatMap(URL.init(string:))
                )
            }

            cache[cacheKey] = enriched
            return enriched
        } catch {
            #if DEBUG
            print("HymnVideoService failed fetching videos for \(cacheKey): \(error.localizedDescription)")
            #endif
            return []
        }
    }

    private func fetchYouTubeMetadata(videoIDs: [String]) async -> [String: YouTubeVideoItemDTO] {
        let apiKey = apiKeyProvider()
        guard !apiKey.isEmpty else { return [:] }

        var uniqueIDs: [String] = []
        var seen = Set<String>()
        for id in videoIDs where seen.insert(id).inserted {
            uniqueIDs.append(id)
        }
        guard !uniqueIDs.isEmpty else { return [:] }

        var results: [String: YouTubeVideoItemDTO] = [:]
        let batchSize = 50
        var startIndex = 0

        while startIndex < uniqueIDs.count {
            guard !Task.isCancelled else { break }
            let endIndex = min(startIndex + batchSize, uniqueIDs.count)
            let batch = Array(uniqueIDs[startIndex..<endIndex])
            startIndex = endIndex

            guard var components = URLComponents(url: Self.youTubeVideosURL, resolvingAgainstBaseURL: false) else {
                continue
            }
            components.queryItems = [
                URLQueryItem(name: "part", value: "snippet,contentDetails"),
                URLQueryItem(name: "id", value: batch.joined(separator: ",")),
                URLQueryItem(name: "key", value: apiKey)
            ]
            guard let url = components.url else { continue }

            var request = URLRequest(url: url)
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            if let bundleID = Bundle.main.bundleIdentifier, !bundleID.isEmpty {
                request.setValue(bundleID, forHTTPHeaderField: "X-Ios-Bundle-Identifier")
            }

            do {
                let (data, response) = try await session.data(for: request)
                guard let httpResponse = response as? HTTPURLResponse,
                      (200...299).contains(httpResponse.statusCode) else {
                    continue
                }
                let decoded = try JSONDecoder().decode(YouTubeVideosResponseDTO.self, from: data)
                for item in decoded.items {
                    results[item.id] = item
                }
            } catch {
                #if DEBUG
                print("HymnVideoService metadata fetch error: \(error.localizedDescription)")
                #endif
            }
        }

        return results
    }
}

// MARK: - Internal DTOs

private struct HymnVideoDTO: Decodable {
    let youtubeId: String
    let url: String
}

private struct YouTubeVideosResponseDTO: Decodable {
    let items: [YouTubeVideoItemDTO]

    private enum CodingKeys: String, CodingKey {
        case items
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.items = try container.decodeIfPresent([YouTubeVideoItemDTO].self, forKey: .items) ?? []
    }
}

private struct YouTubeVideoItemDTO: Decodable {
    let id: String
    let snippet: YouTubeSnippetDTO?
    let contentDetails: YouTubeContentDetailsDTO?
}

private struct YouTubeSnippetDTO: Decodable {
    let title: String?
    let channelTitle: String?
    let thumbnails: [String: YouTubeThumbnailDTO]?
}

private struct YouTubeThumbnailDTO: Decodable {
    let url: String
}

private struct YouTubeContentDetailsDTO: Decodable {
    let duration: String?
}
