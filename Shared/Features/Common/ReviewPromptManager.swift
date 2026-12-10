//
//  ReviewPromptManager.swift
//  ChristInSong
//
//  Created by Tinashe Mzondiwa on 2026-12-10.
//

import Foundation
import Combine

@MainActor
final class ReviewPromptManager: ObservableObject {
    static let shared = ReviewPromptManager()

    enum Trigger: String {
        case hymnReadComplete = "hymn_read_complete"
        case addedToCollection = "collection_saved"
        case presentationCompleted = "presentation_closed"
    }

    enum Keys {
        static let hymnsReadCount = "reviewPrompt.hymnsReadCount"
        static let activeDays = "reviewPrompt.activeDays"
        static let lastPromptedVersion = "reviewPrompt.lastPromptedVersion"
        static let lastPromptedTimestamp = "reviewPrompt.lastPromptedTimestamp"

        static let all = [
            hymnsReadCount,
            activeDays,
            lastPromptedVersion,
            lastPromptedTimestamp
        ]
    }

    static let minimumReadingDuration: TimeInterval = 20
    static let minimumHymnsRead: Int = 5
    static let minimumActiveDays: Int = 2
    static let cooldownInterval: TimeInterval = 90 * 24 * 60 * 60

    @Published private(set) var requestToken: Int = 0

    private let defaults: UserDefaults
    private let currentVersion: String
    private let isUITesting: Bool
    private let calendar: Calendar
    private let logAnalytics: Bool
    private let now: () -> Date

    private var lastRecordedHymnID: UUID?
    private var pendingTask: Task<Void, Never>?

    init(
        defaults: UserDefaults = .standard,
        currentVersion: String = Bundle.versionString,
        isUITesting: Bool = CommandLine.arguments.contains("-UITesting"),
        calendar: Calendar = .current,
        logAnalytics: Bool = true,
        now: @escaping () -> Date = Date.init
    ) {
        self.defaults = defaults
        self.currentVersion = currentVersion
        self.isUITesting = isUITesting
        self.calendar = calendar
        self.logAnalytics = logAnalytics
        self.now = now
    }

    static func resetDefaults(_ defaults: UserDefaults = .standard) {
        for key in Keys.all {
            defaults.removeObject(forKey: key)
        }
    }

    var hymnsReadCount: Int {
        defaults.integer(forKey: Keys.hymnsReadCount)
    }

    var activeDays: [String] {
        defaults.stringArray(forKey: Keys.activeDays) ?? []
    }

    func recordActiveDay() {
        let dayKey = formattedDayKey(for: now())
        var days = activeDays
        if !days.contains(dayKey) {
            days.append(dayKey)
            if days.count > 30 {
                days = Array(days.suffix(30))
            }
            defaults.set(days, forKey: Keys.activeDays)
        }
    }

    func recordHymnOpened(hymnID: UUID) {
        recordActiveDay()
        guard lastRecordedHymnID != hymnID else { return }
        lastRecordedHymnID = hymnID
        defaults.set(hymnsReadCount + 1, forKey: Keys.hymnsReadCount)
    }

    func canPrompt(isAudioPlaying: Bool) -> Bool {
        guard !isUITesting, !isAudioPlaying else { return false }
        guard hymnsReadCount >= Self.minimumHymnsRead else { return false }
        guard activeDays.count >= Self.minimumActiveDays else { return false }

        if let lastVersion = defaults.string(forKey: Keys.lastPromptedVersion),
           lastVersion == currentVersion {
            return false
        }

        let lastTimestamp = defaults.double(forKey: Keys.lastPromptedTimestamp)
        if lastTimestamp > 0 {
            let elapsed = now().timeIntervalSince1970 - lastTimestamp
            if elapsed < Self.cooldownInterval {
                return false
            }
        }

        return true
    }

    @discardableResult
    func evaluateImmediate(trigger: Trigger, isAudioPlaying: Bool) -> Bool {
        guard canPrompt(isAudioPlaying: isAudioPlaying) else { return false }
        markPrompted(trigger: trigger)
        requestToken += 1
        return true
    }

    func requestReviewIfEligible(
        trigger: Trigger,
        isAudioPlaying: @escaping @MainActor () -> Bool,
        settleDelayNanoseconds: UInt64 = 700_000_000
    ) {
        guard canPrompt(isAudioPlaying: isAudioPlaying()) else { return }
        pendingTask?.cancel()
        pendingTask = Task { [weak self] in
            if settleDelayNanoseconds > 0 {
                try? await Task.sleep(nanoseconds: settleDelayNanoseconds)
            }
            guard !Task.isCancelled, let self else { return }
            self.evaluateImmediate(trigger: trigger, isAudioPlaying: isAudioPlaying())
        }
    }

    private func markPrompted(trigger: Trigger) {
        defaults.set(currentVersion, forKey: Keys.lastPromptedVersion)
        defaults.set(now().timeIntervalSince1970, forKey: Keys.lastPromptedTimestamp)

        if logAnalytics {
            AnalyticsManager.shared.logEvent(
                "request_app_review",
                parameters: [
                    "trigger": trigger.rawValue,
                    "hymns_read": hymnsReadCount,
                    "active_days": activeDays.count
                ]
            )
        }
    }

    private func formattedDayKey(for date: Date) -> String {
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        let year = components.year ?? 0
        let month = components.month ?? 0
        let day = components.day ?? 0
        return String(format: "%04d-%02d-%02d", year, month, day)
    }
}
