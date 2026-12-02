//
//  iOSUITests.swift
//  ChristInSongUITests
//
//

import XCTest

@MainActor
final class iOSUITests: XCTestCase {
    
    override func setUpWithError() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        setupSnapshot(app)
        app.launchArguments += ["-UITesting", "-AppleInterfaceStyle", "Dark"]
        app.launch()
    }
    
    func testCaptureAppStoreScreenshots() throws {
        let app = XCUIApplication()
        
        // Wait for hymnal data to finish loading
        _ = app.cells.firstMatch.waitForExistence(timeout: 15)
        sleep(2)
        
        // 1. Home / Hymn List
        snapshot("01_HymnList")
        
        // 2. Open first hymn to capture lyrics / reading view
        let hymnCell = app.cells.matching(NSPredicate(format: "label BEGINSWITH '1 - '")).firstMatch
        if hymnCell.waitForExistence(timeout: 5) {
            hymnCell.tap()
        } else if app.cells.count > 1 {
            app.cells.element(boundBy: 1).tap()
        } else if app.cells.count > 0 {
            app.cells.firstMatch.tap()
        }
        sleep(2)
        snapshot("02_HymnDetail")
        
        // Navigate back to list (exclude hymnal_picker_button which is first in nav bar on iPhone Duo)
        let backPredicate = NSPredicate(format: "identifier != 'hymnal_picker_button' AND (label IN {'Back', 'Retour', 'Atrás', 'Voltar', 'Hymns', 'Cantiques', 'Himnos', 'Hinos'} OR identifier == 'BackButton')")
        let backButton = app.navigationBars.buttons.matching(backPredicate).firstMatch
        let fallbackBack = app.buttons.matching(backPredicate).firstMatch
        if backButton.waitForExistence(timeout: 3) {
            backButton.tap()
            sleep(1)
        } else if fallbackBack.waitForExistence(timeout: 2) {
            fallbackBack.tap()
            sleep(1)
        }
        
        // 3. Navigate to Collections tab (works in en, fr, es, pt on both iPhone & iPhone Duo)
        let collectionsPredicate = NSPredicate(format: "label IN {'Collections', 'Colecciones', 'Coleções'}")
        let collectionsTab = app.tabBars.buttons.matching(collectionsPredicate).firstMatch
        let collectionsFallback = app.buttons.matching(collectionsPredicate).firstMatch
        let targetCollections = collectionsTab.waitForExistence(timeout: 3) ? collectionsTab : (collectionsFallback.waitForExistence(timeout: 2) ? collectionsFallback : nil)
        if let targetCollections {
            targetCollections.tap()
            sleep(1)
            snapshot("03_Collections")
            
            // Switch back to Hymns tab
            let hymnsPredicate = NSPredicate(format: "label IN {'Hymns', 'Cantiques', 'Himnos', 'Hinos'}")
            let hymnsTab = app.tabBars.buttons.matching(hymnsPredicate).firstMatch
            let hymnsFallback = app.buttons.matching(hymnsPredicate).firstMatch
            if hymnsTab.waitForExistence(timeout: 3) {
                hymnsTab.tap()
                sleep(1)
            } else if hymnsFallback.waitForExistence(timeout: 2) {
                hymnsFallback.tap()
                sleep(1)
            } else if app.tabBars.buttons.count > 0 {
                app.tabBars.buttons.element(boundBy: 0).tap()
                sleep(1)
            }
        }
        
        // 4. Open Hymnal list (shows all available hymnals)
        let openPicker: () -> Void = {
            let bookButton = app.buttons["hymnal_picker_button"]
            if bookButton.waitForExistence(timeout: 3) {
                bookButton.tap()
            } else {
                let navTitleButton = app.navigationBars.buttons.matching(
                    NSPredicate(format: "label CONTAINS[c] 'Christ In Song' OR label CONTAINS[c] 'Donnez-Lui' OR label CONTAINS[c] 'Himnario' OR label CONTAINS[c] 'Hinàrio'")
                ).firstMatch
                if navTitleButton.waitForExistence(timeout: 3) {
                    navTitleButton.tap()
                }
            }
        }
        
        openPicker()
        sleep(2)
        
        // Populate Recents with SDA Hymnal & Christ In Song (or Shona & Tswana for English)
        let firstRecentTitle: String
        let secondRecentTitle: String
        let restoreNativeTitle: String?
        if app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Donnez-Lui Gloire'")).firstMatch.exists,
           Locale.preferredLanguages.first?.lowercased().hasPrefix("fr") == true || app.navigationBars["Recueils"].exists {
            firstRecentTitle = "Christ In Song"
            secondRecentTitle = "SDA Hymnal"
            restoreNativeTitle = "Donnez-Lui Gloire"
        } else if app.navigationBars["Himnarios"].exists {
            firstRecentTitle = "Christ In Song"
            secondRecentTitle = "SDA Hymnal"
            restoreNativeTitle = "Himnario Adventista"
        } else if app.navigationBars["Hinários"].exists {
            firstRecentTitle = "Christ In Song"
            secondRecentTitle = "SDA Hymnal"
            restoreNativeTitle = "Hinàrio Adventista"
        } else {
            firstRecentTitle = "Kristu MuNzwiyo"
            secondRecentTitle = "Keresete Mo Kopelong"
            restoreNativeTitle = nil
        }
        
        for title in [firstRecentTitle, secondRecentTitle] {
            let row = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", title)).firstMatch
            if row.waitForExistence(timeout: 3) {
                row.tap()
                sleep(1)
                openPicker()
                sleep(1)
            }
        }
        
        if let nativeTitle = restoreNativeTitle {
            let nativeRow = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", nativeTitle)).firstMatch
            if nativeRow.waitForExistence(timeout: 3) {
                nativeRow.tap()
                sleep(1)
                openPicker()
                sleep(2)
            }
        } else {
            sleep(1)
        }
        
        snapshot("04_HymnalPicker")
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = "HymnalPicker"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}

@MainActor
final class iPhoneDuoUITests: XCTestCase {
    private let syncDir = "/tmp/cis_duo_sync"

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func signalAndWait(readyName: String, doneName: String, timeout: TimeInterval = 45) {
        let readyPath = "\(syncDir)/\(readyName)"
        let donePath = "\(syncDir)/\(doneName)"
        try? FileManager.default.createDirectory(atPath: syncDir, withIntermediateDirectories: true)
        FileManager.default.createFile(atPath: readyPath, contents: Data("1".utf8))

        let deadline = Date().addingTimeInterval(timeout)
        while !FileManager.default.fileExists(atPath: donePath) && Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
    }

    private func openFirstHymn(in app: XCUIApplication) {
        let hymnButton = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '1 - '")).firstMatch
        let hymnText = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH '1 - '")).firstMatch
        if hymnButton.waitForExistence(timeout: 5) {
            hymnButton.tap()
        } else if hymnText.waitForExistence(timeout: 3) {
            hymnText.tap()
        } else if app.cells.count > 0 {
            app.cells.firstMatch.tap()
        }
    }

    private func openHymnalPicker(in app: XCUIApplication) {
        let bookButton = app.buttons["hymnal_picker_button"]
        if bookButton.waitForExistence(timeout: 5) {
            bookButton.tap()
            return
        }
        let navTitleButton = app.navigationBars.buttons.matching(
            NSPredicate(format: "label CONTAINS[c] 'Christ In Song' OR label CONTAINS[c] 'Donnez-Lui' OR label CONTAINS[c] 'Himnario' OR label CONTAINS[c] 'Hinàrio'")
        ).firstMatch
        if navTitleButton.waitForExistence(timeout: 3) {
            navTitleButton.tap()
        }
    }

    /// Captures the 3 iPhone Duo App Store screenshots via host-side `xcrun simctl io`:
    /// 1. Hymns list - Closed (`--display=primary`)
    /// 2. Hymn detail - Open - Show Hymnal picker (`--display=primary-1`)
    /// 3. Hymn detail - Closed (`--display=primary`)
    func testDuoCapture() throws {
        let locale = ProcessInfo.processInfo.environment["DUO_LOCALE"] ?? "en-US"
        let lang = locale.split(separator: "-").first.map(String.init) ?? "en"
        let normalizedLocale = locale.replacingOccurrences(of: "-", with: "_")

        let recentSeed: String
        switch lang {
        case "fr":
            recentSeed = "dg,english,sdah,kinyarwanda,swahili"
        case "es":
            recentSeed = "es,english,sdah,pt,dg"
        case "pt":
            recentSeed = "pt,english,sdah,es,dg"
        default:
            recentSeed = "english,sdah,shona,tswana,swahili"
        }

        let app = XCUIApplication()
        app.launchArguments += [
            "-UITesting",
            "-AppleInterfaceStyle", "Dark",
            "-AppleLanguages", "(\(lang))",
            "-AppleLocale", normalizedLocale,
            "-recentHymnals", recentSeed
        ]
        app.launch()

        // Wait for hymnal data to finish loading
        _ = app.cells.firstMatch.waitForExistence(timeout: 15)
        sleep(2)

        // 1. Hymns list - Closed (primary)
        signalAndWait(readyName: "ready_01", doneName: "done_01")

        // Open Hymn #1 for Hymn detail
        openFirstHymn(in: app)
        sleep(2)

        // 3. Hymn detail - Closed (primary)
        signalAndWait(readyName: "ready_03", doneName: "done_03")

        // Ask host to unfold iPhone Duo to Open
        signalAndWait(readyName: "request_open", doneName: "did_open")
        sleep(1)

        // Show Hymnal picker on top of unfolded Hymn detail
        openHymnalPicker(in: app)
        sleep(2)

        // 2. Hymn detail - Open - Show Hymnal picker (primary-1)
        signalAndWait(readyName: "ready_02", doneName: "done_02")
    }
}
