//
//  TunePlayerTests.swift
//  ChristInSongTests
//
//

import XCTest
@testable import ChristInSong

@MainActor
final class TunePlayerTests: XCTestCase {

    // MARK: - supportsTunes Tests

    func test_supportsTunes_forSDAH_returnsTrue() {
        XCTAssertTrue(TunePlayer.supportsTunes(bookKey: "sdah"))
    }

    func test_supportsTunes_forAllSupportedCISBooks_returnsTrue() {
        let expectedCISBooks = [
            "english",
            "shona",
            "ndebele",
            "tswana",
            "sotho",
            "chichewa",
            "tonga",
            "venda",
            "xitsonga",
            "sepedi"
        ]

        for book in expectedCISBooks {
            XCTAssertTrue(
                TunePlayer.supportsTunes(bookKey: book),
                "Expected \(book) to support tunes"
            )
        }
    }

    func test_supportsTunes_forUnsupportedBooks_returnsFalse() {
        let unsupportedBooks = [
            "afrikaans",
            "swahili",
            "kinyarwanda",
            "pt",
            "es",
            "dg",
            "ru",
            "tumbuka",
            "xhosa",
            "gikuyu",
            "abagusii",
            "dholuo",
            "icibemba",
            "twi",
            "luganda",
            "silozi",
            "unknown_book"
        ]

        for book in unsupportedBooks {
            XCTAssertFalse(
                TunePlayer.supportsTunes(bookKey: book),
                "Expected \(book) not to support tunes"
            )
        }
    }

    // MARK: - canPlayTune Tests

    func test_canPlayTune_forSDAH_withExistingHymn_returnsTrue() {
        XCTAssertTrue(TunePlayer.canPlayTune(bookKey: "sdah", hymnNumber: 1))
        XCTAssertTrue(TunePlayer.canPlayTune(bookKey: "sdah", hymnNumber: 100))
        XCTAssertTrue(TunePlayer.canPlayTune(bookKey: "sdah", hymnNumber: 695))
    }

    func test_canPlayTune_forSDAH_withNonExistentHymn_returnsFalse() {
        XCTAssertFalse(TunePlayer.canPlayTune(bookKey: "sdah", hymnNumber: 999))
    }

    func test_canPlayTune_forCIS_withExistingHymn_returnsTrue() {
        // Hymn 1, 100, 295 exist in CIS
        XCTAssertTrue(TunePlayer.canPlayTune(bookKey: "english", hymnNumber: 1))
        XCTAssertTrue(TunePlayer.canPlayTune(bookKey: "shona", hymnNumber: 1))
        XCTAssertTrue(TunePlayer.canPlayTune(bookKey: "ndebele", hymnNumber: 100))
        XCTAssertTrue(TunePlayer.canPlayTune(bookKey: "tswana", hymnNumber: 295))
    }

    func test_canPlayTune_forCIS_withNonExistentHymn_returnsFalse() {
        // Hymn 600 does not exist in CIS (max is 295)
        XCTAssertFalse(TunePlayer.canPlayTune(bookKey: "english", hymnNumber: 600))
        XCTAssertFalse(TunePlayer.canPlayTune(bookKey: "shona", hymnNumber: 999))
    }

    func test_canPlayTune_forUnsupportedBook_returnsFalseEvenIfNumberMatches() {
        XCTAssertFalse(TunePlayer.canPlayTune(bookKey: "afrikaans", hymnNumber: 1))
        XCTAssertFalse(TunePlayer.canPlayTune(bookKey: "swahili", hymnNumber: 1))
    }

    // MARK: - tuneURL Tests

    func test_tuneURL_forSDAH_returnsZeroPaddedFilename() {
        guard let url = TunePlayer.tuneURL(bookKey: "sdah", hymnNumber: 7) else {
            XCTFail("Expected URL for SDAH hymn 7")
            return
        }
        XCTAssertTrue(url.lastPathComponent == "007.mid")
    }

    func test_tuneURL_forCIS_returnsUnpaddedFilenameInCISFolder() {
        guard let url = TunePlayer.tuneURL(bookKey: "english", hymnNumber: 7) else {
            XCTFail("Expected URL for English hymn 7")
            return
        }
        XCTAssertTrue(url.lastPathComponent == "7.mid")
        XCTAssertTrue(url.path.contains("CIS"))
    }

    // MARK: - activeSubtitle Tests

    func test_activeSubtitle_forSDAH_returnsSDAHPrefix() {
        let sut = TunePlayer()
        sut.load(bookKey: "sdah", hymnNumber: 55, title: "Some Hymn")
        XCTAssertEqual(sut.activeSubtitle, "SDAH 55")
    }

    func test_activeSubtitle_forCIS_withBookTitle_returnsBookTitlePrefix() {
        let sut = TunePlayer()
        sut.load(bookKey: "shona", hymnNumber: 1, title: "Ridza Tsuri", bookTitle: "Kristu MuNzwiyo")
        XCTAssertEqual(sut.activeSubtitle, "Kristu MuNzwiyo 1")
    }

    func test_activeSubtitle_forCIS_withoutBookTitle_returnsChristInSongPrefix() {
        let sut = TunePlayer()
        sut.load(bookKey: "english", hymnNumber: 1, title: "Singing With Grace")
        XCTAssertEqual(sut.activeSubtitle, "Christ In Song 1")
    }
}
