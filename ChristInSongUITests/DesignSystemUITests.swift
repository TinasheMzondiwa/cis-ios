//
//  DesignSystemUITests.swift
//  ChristInSongUITests
//

import XCTest

@MainActor
final class DesignSystemUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func saveScreenshot(_ name: String) {
        let screenshot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)

        let outDir = URL(fileURLWithPath: "/tmp/cis_ds_screenshots", isDirectory: true)
        try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
        try? screenshot.pngRepresentation.write(to: outDir.appendingPathComponent("\(name).png"))
    }

    func testAppearanceSheetAndRedesignedScreens() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-UITesting", "-AppleInterfaceStyle", "Dark"]
        app.launch()

        // 1. Verify redesigned Hymns list loads
        XCTAssertTrue(app.cells.firstMatch.waitForExistence(timeout: 15))
        sleep(1)
        saveScreenshot("01_hymns_dark")

        // 2. Open Hymn #1 to verify redesigned HymnInfoUIView & Chorus/Verse layout
        let hymnPredicate = NSPredicate(format: "label BEGINSWITH '1 - '")
        let firstHymnCell = app.cells.matching(hymnPredicate).firstMatch
        let firstHymnButton = app.buttons.matching(hymnPredicate).firstMatch
        if firstHymnCell.waitForExistence(timeout: 3) {
            firstHymnCell.tap()
        } else if firstHymnButton.waitForExistence(timeout: 3) {
            firstHymnButton.tap()
        } else {
            app.cells.firstMatch.tap()
        }
        sleep(1)
        saveScreenshot("02_hymn_reader_dark")

        // Navigate back
        let backPredicate = NSPredicate(format: "identifier != 'hymnal_picker_button' AND (label IN {'Back', 'Hymns'} OR identifier == 'BackButton')")
        let backButton = app.navigationBars.buttons.matching(backPredicate).firstMatch
        if backButton.waitForExistence(timeout: 3) {
            backButton.tap()
            sleep(1)
        }

        // 3. Open Hymnals Picker sheet/cover to verify DSCard All Hymnals list
        let pickerButton = app.buttons["hymnal_picker_button"]
        if pickerButton.waitForExistence(timeout: 3) {
            pickerButton.tap()
            sleep(1)
            saveScreenshot("03_hymnals_dark")

            // Dismiss Hymnals sheet
            let closeBtn = app.navigationBars.buttons.firstMatch
            if closeBtn.waitForExistence(timeout: 3) {
                closeBtn.tap()
                sleep(1)
            }
        }

        // 4. Switch to Info tab and verify redesigned AppScope-style Settings/Info cards
        let infoTab = app.tabBars.buttons["Info"]
        let infoFallback = app.buttons["Info"]
        if infoTab.waitForExistence(timeout: 3) {
            infoTab.tap()
        } else if infoFallback.waitForExistence(timeout: 3) {
            infoFallback.tap()
        }
        sleep(1)
        saveScreenshot("04_info_dark")

        // 5. Open Appearance sheet and verify Theme & Font tabs
        let appearanceButton = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Appearance'")).firstMatch
        XCTAssertTrue(appearanceButton.waitForExistence(timeout: 5))
        appearanceButton.tap()
        sleep(1)
        saveScreenshot("05_appearance_theme_dark")

        // Switch segmented control to Font tab
        let fontSegment = app.buttons["Font"]
        if fontSegment.waitForExistence(timeout: 3) {
            fontSegment.tap()
            sleep(1)
            saveScreenshot("06_appearance_font_dark")
        }

        // Switch back to Theme tab and select Light mode
        let themeSegment = app.buttons["Theme"]
        if themeSegment.waitForExistence(timeout: 3) {
            themeSegment.tap()
            sleep(1)
            let lightTile = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Light'")).firstMatch
            if lightTile.waitForExistence(timeout: 3) {
                lightTile.tap()
                sleep(1)
                saveScreenshot("07_appearance_light")
            }
        }
    }

    func testAllBottomSheetsRenderCleanly() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-UITesting", "-AppleInterfaceStyle", "Dark"]
        app.launch()

        XCTAssertTrue(app.cells.firstMatch.waitForExistence(timeout: 15))
        sleep(1)

        // 1. Open Hymn #1 -> More Menu -> Text Format (TextSettingsView sheet)
        app.cells.firstMatch.tap()
        sleep(1)

        let moreMenu = app.buttons["hymn_more_menu"]
        XCTAssertTrue(moreMenu.waitForExistence(timeout: 5))
        moreMenu.tap()
        sleep(1)

        let textFormatBtn = app.buttons["Text Format"]
        if textFormatBtn.waitForExistence(timeout: 3) {
            textFormatBtn.tap()
            sleep(1)
            saveScreenshot("sheet_01_text_settings")

            // Dismiss sheet by tapping above it
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.15)).tap()
            sleep(1)
        }

        // 2. Open More Menu -> Add to Collection (AddToCollectionView sheet)
        if moreMenu.waitForExistence(timeout: 3) {
            moreMenu.tap()
            sleep(1)
            let addCollectionBtn = app.buttons["Add to Collection"]
            if addCollectionBtn.waitForExistence(timeout: 3) {
                addCollectionBtn.tap()
                sleep(1)
                saveScreenshot("sheet_02_add_to_collection")

                let closeBtn = app.navigationBars.buttons.firstMatch
                if closeBtn.waitForExistence(timeout: 3) {
                    closeBtn.tap()
                    sleep(1)
                }
            }
        }

        // 3. Open NumberPickerView sheet on HymnView
        let numberButtons = app.navigationBars.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'number' OR identifier == 'number'"))
        if numberButtons.firstMatch.exists {
            numberButtons.firstMatch.tap()
            sleep(1)
            saveScreenshot("sheet_03_number_picker")
        }
    }

    func testPresentationModeFlow() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-UITesting", "-AppleInterfaceStyle", "Dark"]
        app.launch()

        XCTAssertTrue(app.cells.firstMatch.waitForExistence(timeout: 15))
        sleep(1)

        // Open Hymn #1 -> More Menu -> Present
        app.cells.firstMatch.tap()
        sleep(1)

        let moreMenu = app.buttons["hymn_more_menu"]
        XCTAssertTrue(moreMenu.waitForExistence(timeout: 5))
        moreMenu.tap()
        sleep(1)

        let presentBtn = app.buttons["Present"]
        XCTAssertTrue(presentBtn.waitForExistence(timeout: 5))
        presentBtn.tap()
        sleep(1)

        // 1. Verse 1 with controls visible
        saveScreenshot("pres_01_verse_controls")

        // 2. Swipe left to Chorus slide
        app.swipeLeft()
        sleep(1)
        saveScreenshot("pres_02_chorus_slide")

        // 3. Open bottom-right overflow menu
        let presMenu = app.buttons["presentation_more_menu"]
        XCTAssertTrue(presMenu.waitForExistence(timeout: 5))
        presMenu.tap()
        sleep(1)
        saveScreenshot("pres_03_more_menu")

        // 4. Open Background theme sheet
        let bgThemeBtn = app.buttons["Background theme"]
        XCTAssertTrue(bgThemeBtn.waitForExistence(timeout: 5))
        bgThemeBtn.tap()
        sleep(1)
        saveScreenshot("pres_04_theme_sheet")

        // Dismiss theme sheet
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.20)).tap()
        sleep(1)

        // 5. Test Go to Hymn inside Presentation Mode (jump to Hymn #99)
        presMenu.tap()
        sleep(1)
        let goToHymnBtn = app.buttons["Go to Hymn"]
        if goToHymnBtn.waitForExistence(timeout: 3) {
            goToHymnBtn.tap()
            sleep(1)
            let nineBtn = app.buttons["9"]
            if nineBtn.waitForExistence(timeout: 3) {
                nineBtn.tap()
                nineBtn.tap()
                let goBtn = app.buttons["go_to_hymn_button"]
                if goBtn.exists {
                    goBtn.tap()
                    sleep(1)
                }
            }
        }

        // 6. Tap center of screen to enter immersive chrome-hidden state
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        sleep(1)
        saveScreenshot("pres_05_immersive_hidden")

        // Tap again to bring controls back and dismiss
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        sleep(1)
        let closeBtn = app.buttons["presentation_close_button"]
        XCTAssertTrue(closeBtn.waitForExistence(timeout: 5))
        closeBtn.tap()
    }
}
