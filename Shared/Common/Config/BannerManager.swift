//
//  BannerManager.swift
//  ChristInSong
//
//  Created by Tinashe Mzondiwa on 2026-06-04.
//

import Foundation
import SwiftUI
import FirebaseRemoteConfig

@MainActor
class BannerManager: ObservableObject {
    static let shared = BannerManager()
    private static let showSupportBannerKey = "cfg_show_support_banner"
    private static let videosEnabledKey = "cfg_videos_enabled"
    private static let lyricsRefreshEnabledKey = "cfg_lyrics_refresh_enabled"
    
    @Published var shouldShowRemoteBanner: Bool = false
    @Published private(set) var isVideosEnabled: Bool = false
    private var isLyricsRefreshEnabled: Bool = false
    @AppStorage("hasDismissedSupportBanner") private var hasDismissed: Bool = false
    
    private var hasFetched: Bool = false
    private var activeFetchTask: Task<Void, Never>?
    
    // Final computed property to determine if the banner actually renders
    var isBannerVisible: Bool {
        shouldShowRemoteBanner && !hasDismissed
    }
    
    private init() {
        configureRemoteConfig()
    }
    
    private func configureRemoteConfig() {
        let remoteConfig = RemoteConfig.remoteConfig()
        let settings = RemoteConfigSettings()
        #if DEBUG
        settings.minimumFetchInterval = 60
        #else
        settings.minimumFetchInterval = 3600
        #endif
        remoteConfig.configSettings = settings
        
        remoteConfig.setDefaults([
            Self.showSupportBannerKey: false as NSObject,
            Self.videosEnabledKey: false as NSObject,
            Self.lyricsRefreshEnabledKey: false as NSObject
        ])
        
        applyValues(from: remoteConfig)
    }
    
    private func applyValues(from remoteConfig: RemoteConfig) {
        self.shouldShowRemoteBanner = remoteConfig[Self.showSupportBannerKey].boolValue
        self.isVideosEnabled = remoteConfig[Self.videosEnabledKey].boolValue
        self.isLyricsRefreshEnabled = remoteConfig[Self.lyricsRefreshEnabledKey].boolValue
    }
    
    func fetchBannerStatus() async {
        if let activeFetchTask {
            await activeFetchTask.value
            return
        }
        
        let task = Task { @MainActor in
            let remoteConfig = RemoteConfig.remoteConfig()
            do {
                let status = try await remoteConfig.fetchAndActivate()
                if status == .successFetchedFromRemote || status == .successUsingPreFetchedData {
                    self.applyValues(from: remoteConfig)
                }
                self.hasFetched = true
            } catch {
                print("Error fetching Firebase Remote Config: \(error.localizedDescription)")
                self.applyValues(from: remoteConfig)
            }
        }
        
        activeFetchTask = task
        await task.value
        activeFetchTask = nil
    }
    
    func resolveVideosEnabled() async -> Bool {
        if !hasFetched {
            await fetchBannerStatus()
        }
        return isVideosEnabled
    }
    
    func resolveLyricsRefreshEnabled() async -> Bool {
        // Don't wait for a fetch if the last saved value is already on.
        if !hasFetched, !isLyricsRefreshEnabled {
            await fetchBannerStatus()
        }
        return isLyricsRefreshEnabled
    }
    
    func dismissBanner() {
        hasDismissed = true
        // Instantly triggers UI updates since isBannerVisible depends on it
        objectWillChange.send()
    }
}
