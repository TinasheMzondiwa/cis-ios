//
//  ChristInSongApp.swift
//  Shared
//
//  Created by Tinashe  on 2020/07/14.
//

import SwiftUI

@main
struct ChristInSongApp: App {
    
    @UIApplicationDelegateAdaptor(ChristInSongAppDelegate.self) var appDelegate
    let viewModel: CISAppViewModel
    @StateObject private var manager = StoreManager.shared
    @StateObject private var tunePlayer = TunePlayer()
    
    init() {
        if CommandLine.arguments.contains("-UITesting") {
            UserDefaults.standard.removeObject(forKey: String.selectedBook)
            UserDefaults.standard.removeObject(forKey: "recentHymnals")
            UserDefaults.standard.removeObject(forKey: "appThemePreference")
            UserDefaults.standard.removeObject(forKey: "appUIFontDesign")
            UserDefaults.standard.set(Bundle.versionString, forKey: "lastSeenWhatsNewVersion")
            UserDefaults.standard.set(true, forKey: "hasSeenOnboarding")
            UserDefaults.standard.set(true, forKey: "hasDismissedSupportBanner")
            ReviewPromptManager.resetDefaults()
        }
        let store = CISCoreDataStore()
        viewModel = CISAppViewModel(
            store: store,
            isLyricsRefreshEnabled: { await BannerManager.shared.resolveLyricsRefreshEnabled() }
        )
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .dsAppearance()
                .environmentObject(viewModel)
                .environmentObject(manager)
                .environmentObject(tunePlayer)
        }
    }
}


struct ChristInSongApp_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
