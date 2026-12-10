//
//  StoreHymn+Extensions.swift
//  ChristInSong
//
//  Created by Tinashe Mzondiwa on 2026-06-03.
//

import Foundation
import SwiftUI

struct HymnSearchPreview: Equatable {
    let lines: [String]
    let sectionLabel: String?

    var text: String {
        lines.joined(separator: "\n")
    }
}

extension StoreHymn {
    func searchLyricPreview(matching query: String, refrainLabel: String? = nil) -> HymnSearchPreview {
        let cleanedSections: [(lyric: StoreLyric, lines: [String])] = lyrics.compactMap { lyric in
            let validLines = lyric.lines
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
            return validLines.isEmpty ? nil : (lyric, validLines)
        }

        guard !cleanedSections.isEmpty else {
            return HymnSearchPreview(lines: [], sectionLabel: nil)
        }

        let openingSectionIndex = cleanedSections.firstIndex(where: { $0.lyric.type != "refrain" }) ?? 0
        var openingLines = Array(cleanedSections[openingSectionIndex].lines.prefix(2))
        if openingLines.count < 2 {
            for idx in (openingSectionIndex + 1)..<cleanedSections.count {
                for line in cleanedSections[idx].lines {
                    openingLines.append(line)
                    if openingLines.count == 2 { break }
                }
                if openingLines.count == 2 { break }
            }
        }

        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedQuery.isEmpty else {
            return HymnSearchPreview(lines: openingLines, sectionLabel: nil)
        }

        let normalizedQuery = trimmedQuery.normalizedForSearch
        let openingJoined = openingLines.joined(separator: " ")

        let matchesNumber = "\(number)".starts(with: trimmedQuery)
            || "\(number) - \(title)".localizedCaseInsensitiveContains(trimmedQuery)
        let matchesTitle = (!normalizedQuery.isEmpty && normalizedTitle.contains(normalizedQuery))
            || title.localizedCaseInsensitiveContains(trimmedQuery)
            || (titleEnglish?.localizedCaseInsensitiveContains(trimmedQuery) == true)
        let matchesOpening = (!normalizedQuery.isEmpty && openingJoined.normalizedForSearch.contains(normalizedQuery))
            || openingJoined.localizedCaseInsensitiveContains(trimmedQuery)

        if matchesNumber || matchesTitle || matchesOpening {
            return HymnSearchPreview(lines: openingLines, sectionLabel: nil)
        }

        // 1. Single-line match in deeper stanzas
        for section in cleanedSections {
            let sectionLines = section.lines
            for (lineIdx, line) in sectionLines.enumerated() {
                let isMatch = (!normalizedQuery.isEmpty && line.normalizedForSearch.contains(normalizedQuery))
                    || line.localizedCaseInsensitiveContains(trimmedQuery)
                if isMatch {
                    let couplet: [String]
                    if lineIdx + 1 < sectionLines.count {
                        couplet = [sectionLines[lineIdx], sectionLines[lineIdx + 1]]
                    } else if lineIdx > 0 {
                        couplet = [sectionLines[lineIdx - 1], sectionLines[lineIdx]]
                    } else {
                        couplet = [line]
                    }
                    let label = couplet == openingLines ? nil : previewSectionLabel(for: section.lyric, refrainLabel: refrainLabel)
                    return HymnSearchPreview(lines: couplet, sectionLabel: label)
                }
            }
        }

        // 2. Cross-line phrase match spanning two consecutive lines in a stanza
        for section in cleanedSections where section.lines.count >= 2 {
            let sectionLines = section.lines
            for lineIdx in 0..<(sectionLines.count - 1) {
                let pairJoined = "\(sectionLines[lineIdx]) \(sectionLines[lineIdx + 1])"
                let isPairMatch = (!normalizedQuery.isEmpty && pairJoined.normalizedForSearch.contains(normalizedQuery))
                    || pairJoined.localizedCaseInsensitiveContains(trimmedQuery)
                if isPairMatch {
                    let couplet = [sectionLines[lineIdx], sectionLines[lineIdx + 1]]
                    let label = couplet == openingLines ? nil : previewSectionLabel(for: section.lyric, refrainLabel: refrainLabel)
                    return HymnSearchPreview(lines: couplet, sectionLabel: label)
                }
            }
        }

        return HymnSearchPreview(lines: openingLines, sectionLabel: nil)
    }

    private func previewSectionLabel(for lyric: StoreLyric, refrainLabel: String?) -> String? {
        if lyric.type == "refrain" {
            if let trimmed = refrainLabel?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty {
                return trimmed
            }
            return NSLocalizedString("Hymn.Chorus", comment: "")
        }
        if let index = lyric.index, index > 1 {
            return "v. \(index)"
        }
        return nil
    }

    func shareText(refrainLabel: String? = nil) -> String {
        var shareText = "\(number). \(title)\n\n"
        
        let allVerses = lyrics.filter { $0.type != "refrain" }
        let firstRefrain = lyrics.first { $0.type == "refrain" }
        
        var lyricsToPrint: [StoreLyric] = []
        if let firstVerse = allVerses.first {
            lyricsToPrint.append(firstVerse)
            if let firstRefrain {
                lyricsToPrint.append(firstRefrain)
            }
            if allVerses.count > 1 {
                lyricsToPrint.append(contentsOf: allVerses.dropFirst())
            }
        } else {
            lyricsToPrint = lyrics
        }
        
        let formattedLyrics = lyricsToPrint.map { lyric in
            var sectionText = ""
            if lyric.type == "refrain" {
                let label = refrainLabel ?? NSLocalizedString("Hymn.Chorus", comment: "")
                sectionText += "[\(label)]\n"
            } else if let index = lyric.index, index > 0 {
                sectionText += "\(index)\n"
            }
            sectionText += lyric.lines.joined(separator: "\n")
            return sectionText
        }
        
        shareText += formattedLyrics.joined(separator: "\n\n")
        return shareText
    }
}

extension String {
    /// Builds an `AttributedString` highlighting all matches of `query` using the same case-,
    /// diacritic-, apostrophe-, and punctuation-insensitive rules as `normalizedForSearch`.
    func highlightedForSearch(
        query: String,
        baseColor: Color,
        baseFont: Font? = nil,
        highlightColor: Color,
        highlightFont: Font? = nil
    ) -> AttributedString {
        var attributed = AttributedString(self)
        attributed.foregroundColor = baseColor
        if let baseFont {
            attributed.font = baseFont
        }

        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedQuery.isEmpty, !self.isEmpty else {
            return attributed
        }

        let normalizedQuery = trimmedQuery.normalizedForSearch
        if !normalizedQuery.isEmpty {
            var normalizedScalars = String.UnicodeScalarView()
            var scalarMap: [(start: String.Index, end: String.Index)] = []
            normalizedScalars.reserveCapacity(self.unicodeScalars.count)
            scalarMap.reserveCapacity(self.unicodeScalars.count)

            var lastWasSpace = true
            var idx = self.startIndex
            while idx < self.endIndex {
                let nextIdx = self.index(after: idx)
                let folded = String(self[idx..<nextIdx]).folding(
                    options: [.caseInsensitive, .diacriticInsensitive],
                    locale: .current
                )

                for scalar in folded.unicodeScalars {
                    if scalar == "'" || scalar == "\u{2019}" || scalar == "\u{2018}" {
                        continue
                    } else if CharacterSet.alphanumerics.contains(scalar) {
                        normalizedScalars.append(scalar)
                        scalarMap.append((start: idx, end: nextIdx))
                        lastWasSpace = false
                    } else if !lastWasSpace {
                        normalizedScalars.append(" ")
                        scalarMap.append((start: idx, end: nextIdx))
                        lastWasSpace = true
                    }
                }
                idx = nextIdx
            }

            if normalizedScalars.last == " " {
                normalizedScalars.removeLast()
                scalarMap.removeLast()
            }

            let normalizedSelf = String(normalizedScalars)
            if normalizedSelf.unicodeScalars.count == scalarMap.count, !normalizedSelf.isEmpty {
                var searchStart = normalizedSelf.startIndex
                var matchedAny = false
                while searchStart < normalizedSelf.endIndex,
                      let matchRange = normalizedSelf.range(of: normalizedQuery, range: searchStart..<normalizedSelf.endIndex),
                      let lowerScalar = matchRange.lowerBound.samePosition(in: normalizedSelf.unicodeScalars),
                      let upperScalar = matchRange.upperBound.samePosition(in: normalizedSelf.unicodeScalars) {
                    let startOffset = normalizedSelf.unicodeScalars.distance(
                        from: normalizedSelf.unicodeScalars.startIndex,
                        to: lowerScalar
                    )
                    let endOffset = normalizedSelf.unicodeScalars.distance(
                        from: normalizedSelf.unicodeScalars.startIndex,
                        to: upperScalar
                    )
                    if startOffset >= 0, endOffset > startOffset, endOffset <= scalarMap.count {
                        let origStart = scalarMap[startOffset].start
                        let origEnd = scalarMap[endOffset - 1].end
                        if origStart < origEnd, let attrRange = Range(origStart..<origEnd, in: attributed) {
                            attributed[attrRange].foregroundColor = highlightColor
                            if let highlightFont {
                                attributed[attrRange].font = highlightFont
                            }
                            matchedAny = true
                        }
                    }
                    searchStart = matchRange.upperBound
                }
                if matchedAny {
                    return attributed
                }
            }
        }

        // Fallback: direct case/diacritic-insensitive substring match
        var rawSearchStart = self.startIndex
        while rawSearchStart < self.endIndex,
              let rawRange = self.range(
                  of: trimmedQuery,
                  options: [.caseInsensitive, .diacriticInsensitive],
                  range: rawSearchStart..<self.endIndex
              ) {
            if rawRange.lowerBound < rawRange.upperBound,
               let attrRange = Range(rawRange, in: attributed) {
                attributed[attrRange].foregroundColor = highlightColor
                if let highlightFont {
                    attributed[attrRange].font = highlightFont
                }
            }
            rawSearchStart = rawRange.upperBound
        }

        return attributed
    }
}
