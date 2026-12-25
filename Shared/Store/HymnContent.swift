//
//  HymnContent.swift
//  ChristInSong
//
//  Created by Tinashe Mzondiwa on 2026-12-25.
//

import Foundation

/// A hymn as published by the content API.
public struct HymnContent: Decodable, Equatable, Sendable {
    public let title: String
    public let titleEnglish: String?
    public let hymnalReferences: String?
    public let lyrics: [StoreLyric]
    public let revision: Int

    public init(
        title: String,
        titleEnglish: String? = nil,
        hymnalReferences: String? = nil,
        lyrics: [StoreLyric],
        revision: Int = 0
    ) {
        self.title = title
        self.titleEnglish = titleEnglish?.trimmedOrNil
        self.hymnalReferences = hymnalReferences?.trimmedOrNil
        self.lyrics = lyrics
        self.revision = revision
    }

    private enum CodingKeys: String, CodingKey {
        case title, lyrics, revision
        case titleEnglish = "title_english"
        case hymnalReferences = "hymnal_references"
    }

    private struct Lyric: Decodable {
        let type: String
        let index: Int?
        let lines: [String]?
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let lyrics = try container.decodeIfPresent([Lyric].self, forKey: .lyrics) ?? []

        self.init(
            title: try container.decode(String.self, forKey: .title),
            titleEnglish: try container.decodeIfPresent(String.self, forKey: .titleEnglish),
            hymnalReferences: try container.decodeIfPresent(String.self, forKey: .hymnalReferences),
            lyrics: lyrics.map { StoreLyric(type: $0.type, index: $0.index, lines: $0.lines ?? []) },
            revision: try container.decodeIfPresent(Int.self, forKey: .revision) ?? 0
        )
    }
}

private extension String {
    var trimmedOrNil: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
