//
//  HymnVideo.swift
//  ChristInSong
//

import Foundation

struct HymnVideo: Identifiable, Equatable, Hashable, Sendable {
    var id: String { youtubeId }

    let youtubeId: String
    let url: String
    var title: String? = nil
    var channelTitle: String? = nil
    var duration: String? = nil
    var thumbnailURL: URL? = nil

    var resolvedThumbnailURL: URL? {
        if let thumbnailURL {
            return thumbnailURL
        }
        let trimmed = youtubeId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return URL(string: "https://i.ytimg.com/vi/\(trimmed)/mqdefault.jpg")
    }

    var durationLabel: String? {
        guard let duration else { return nil }
        return ISO8601DurationFormatter.format(duration)
    }
}

enum ISO8601DurationFormatter {
    /// Parses an ISO-8601 duration string (e.g. "PT4M12S", "PT1H02M05S") into a compact "m:ss" or "h:mm:ss" label.
    static func format(_ isoString: String) -> String? {
        let trimmed = isoString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix("P"), trimmed.count > 1 else { return nil }

        let pattern = #"^P(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)(?:\.\d+)?S)?)?$"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(
                in: trimmed,
                range: NSRange(trimmed.startIndex..., in: trimmed)
              ) else {
            return nil
        }

        func intGroup(_ index: Int) -> Int? {
            let range = match.range(at: index)
            guard range.location != NSNotFound,
                  let swiftRange = Range(range, in: trimmed) else {
                return nil
            }
            return Int(trimmed[swiftRange])
        }

        let days = intGroup(1)
        let hoursPart = intGroup(2)
        let minutesPart = intGroup(3)
        let secondsPart = intGroup(4)

        // Reject bare "P" or "PT" with no duration components
        guard days != nil || hoursPart != nil || minutesPart != nil || secondsPart != nil else {
            return nil
        }

        let totalSeconds =
            ((days ?? 0) * 86_400) +
            ((hoursPart ?? 0) * 3_600) +
            ((minutesPart ?? 0) * 60) +
            (secondsPart ?? 0)

        guard totalSeconds >= 0 else { return nil }

        let hours = totalSeconds / 3_600
        let minutes = (totalSeconds % 3_600) / 60
        let seconds = totalSeconds % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%d:%02d", minutes, seconds)
        }
    }
}
