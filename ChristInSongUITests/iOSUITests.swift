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
        
        // Navigate back to list
        let backButton = app.navigationBars.buttons.firstMatch
        if backButton.waitForExistence(timeout: 3) {
            backButton.tap()
            sleep(1)
        }
        
        // 3. Navigate to Collections tab (works in en, fr, es, pt)
        let collectionsTab = app.tabBars.buttons.matching(
            NSPredicate(format: "label IN {'Collections', 'Colecciones', 'Coleções'}")
        ).firstMatch
        if collectionsTab.waitForExistence(timeout: 3) {
            collectionsTab.tap()
            sleep(1)
            snapshot("03_Collections")
            
            // Switch back to Hymns tab
            let hymnsTab = app.tabBars.buttons.matching(
                NSPredicate(format: "label IN {'Hymns', 'Cantiques', 'Himnos', 'Hinos'}")
            ).firstMatch
            if hymnsTab.waitForExistence(timeout: 3) {
                hymnsTab.tap()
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
