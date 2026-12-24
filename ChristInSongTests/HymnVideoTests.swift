//
//  HymnVideoTests.swift
//  ChristInSongTests
//

import XCTest
@testable import ChristInSong

final class HymnVideoTests: XCTestCase {

    // MARK: - ISO8601DurationFormatter Tests

    func test_durationFormatter_formatsMinutesAndSeconds() {
        XCTAssertEqual(ISO8601DurationFormatter.format("PT4M12S"), "4:12")
        XCTAssertEqual(ISO8601DurationFormatter.format("PT5M4S"), "5:04")
        XCTAssertEqual(ISO8601DurationFormatter.format("PT45S"), "0:45")
        XCTAssertEqual(ISO8601DurationFormatter.format("PT2M"), "2:00")
        XCTAssertEqual(ISO8601DurationFormatter.format("PT0S"), "0:00")
        XCTAssertEqual(ISO8601DurationFormatter.format("PT3M09.4S"), "3:09")
    }

    func test_durationFormatter_formatsHoursMinutesAndSeconds() {
        XCTAssertEqual(ISO8601DurationFormatter.format("PT1H2M5S"), "1:02:05")
        XCTAssertEqual(ISO8601DurationFormatter.format("PT1H"), "1:00:00")
        XCTAssertEqual(ISO8601DurationFormatter.format("P1DT2H3M4S"), "26:03:04")
    }

    func test_durationFormatter_rejectsInvalidStrings() {
        XCTAssertNil(ISO8601DurationFormatter.format(""))
        XCTAssertNil(ISO8601DurationFormatter.format("P"))
        XCTAssertNil(ISO8601DurationFormatter.format("PT"))
        XCTAssertNil(ISO8601DurationFormatter.format("-PT4M12S"))
        XCTAssertNil(ISO8601DurationFormatter.format("4:12"))
        XCTAssertNil(ISO8601DurationFormatter.format("invalid"))
    }

    // MARK: - HymnVideo Model Tests

    func test_hymnVideo_resolvedThumbnailURL_fallsBackToYouTubeMqDefault() {
        let video = HymnVideo(youtubeId: "R1NqFNjopsM", url: "https://youtu.be/R1NqFNjopsM")
        XCTAssertEqual(
            video.resolvedThumbnailURL?.absoluteString,
            "https://i.ytimg.com/vi/R1NqFNjopsM/mqdefault.jpg"
        )
    }

    func test_hymnVideo_resolvedThumbnailURL_prefersExplicitThumbnail() {
        let explicit = URL(string: "https://i.ytimg.com/vi/R1NqFNjopsM/hqdefault.jpg")!
        let video = HymnVideo(
            youtubeId: "R1NqFNjopsM",
            url: "https://youtu.be/R1NqFNjopsM",
            thumbnailURL: explicit
        )
        XCTAssertEqual(video.resolvedThumbnailURL, explicit)
    }

    // MARK: - YouTubePlayerFailure Mapping Tests

    func test_youTubePlayerFailure_mapsErrorCodesAndRetryability() {
        XCTAssertEqual(YouTubePlayerFailure.from(errorCode: 2), .invalidRequest)
        XCTAssertFalse(YouTubePlayerFailure.invalidRequest.canRetry)

        XCTAssertEqual(YouTubePlayerFailure.from(errorCode: 5), .playbackError)
        XCTAssertTrue(YouTubePlayerFailure.playbackError.canRetry)

        XCTAssertEqual(YouTubePlayerFailure.from(errorCode: 100), .videoNotFound)
        XCTAssertFalse(YouTubePlayerFailure.videoNotFound.canRetry)

        XCTAssertEqual(YouTubePlayerFailure.from(errorCode: 101), .embeddingDisabled)
        XCTAssertEqual(YouTubePlayerFailure.from(errorCode: 150), .embeddingDisabled)
        XCTAssertEqual(YouTubePlayerFailure.from(errorCode: 153), .embeddingDisabled)
        XCTAssertFalse(YouTubePlayerFailure.embeddingDisabled.canRetry)

        XCTAssertTrue(YouTubePlayerFailure.initializationTimeout.canRetry)
    }

    // MARK: - HymnVideoService Tests

    func test_fetchVideos_enrichesContentAPIItemsWithYouTubeMetadata() async {
        let recorder = RequestRecorder()
        let session = makeStubbedSession { request in
            recorder.record(request)
            let url = try XCTUnwrap(request.url)

            if url.host == "api.christinsong.app" {
                XCTAssertEqual(url.path, "/shona/22/videos.json")
                let body = """
                [
                  { "youtubeId": "R1NqFNjopsM", "url": "https://youtu.be/R1NqFNjopsM" },
                  { "youtubeId": "eE9ejrgniGM", "url": "https://youtu.be/eE9ejrgniGM" }
                ]
                """
                return (HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!, Data(body.utf8))
            } else if url.host == "www.googleapis.com" {
                XCTAssertEqual(url.path, "/youtube/v3/videos")
                let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
                let queryMap = Dictionary(
                    uniqueKeysWithValues: (components?.queryItems ?? []).map { ($0.name, $0.value ?? "") }
                )
                XCTAssertEqual(queryMap["part"], "snippet,contentDetails")
                XCTAssertEqual(queryMap["id"], "R1NqFNjopsM,eE9ejrgniGM")
                XCTAssertEqual(queryMap["key"], "test-api-key")

                let body = """
                {
                  "items": [
                    {
                      "id": "R1NqFNjopsM",
                      "snippet": {
                        "title": "Virtual Hymns Singles | Kuneni",
                        "channelTitle": "Virtual Hymns",
                        "thumbnails": {
                          "default": { "url": "https://i.ytimg.com/vi/R1NqFNjopsM/default.jpg" },
                          "medium": { "url": "https://i.ytimg.com/vi/R1NqFNjopsM/mqdefault.jpg" }
                        }
                      },
                      "contentDetails": { "duration": "PT4M12S" }
                    }
                  ]
                }
                """
                return (HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!, Data(body.utf8))
            }

            XCTFail("Unexpected request URL: \(url)")
            throw URLError(.badURL)
        }

        let sut = HymnVideoService(session: session, apiKeyProvider: { "test-api-key" })
        let videos = await sut.fetchVideos(catalog: "shona", number: 22)

        XCTAssertEqual(videos.count, 2)
        XCTAssertEqual(videos[0].youtubeId, "R1NqFNjopsM")
        XCTAssertEqual(videos[0].title, "Virtual Hymns Singles | Kuneni")
        XCTAssertEqual(videos[0].channelTitle, "Virtual Hymns")
        XCTAssertEqual(videos[0].durationLabel, "4:12")
        XCTAssertEqual(videos[0].thumbnailURL?.absoluteString, "https://i.ytimg.com/vi/R1NqFNjopsM/mqdefault.jpg")

        // Second item missing from YouTube metadata response still keeps fallback fields
        XCTAssertEqual(videos[1].youtubeId, "eE9ejrgniGM")
        XCTAssertNil(videos[1].title)
        XCTAssertEqual(videos[1].resolvedThumbnailURL?.absoluteString, "https://i.ytimg.com/vi/eE9ejrgniGM/mqdefault.jpg")

        // Cached second call does not trigger network requests again
        let countBeforeCacheHit = recorder.count
        let cached = await sut.fetchVideos(catalog: "shona", number: 22)
        XCTAssertEqual(cached, videos)
        XCTAssertEqual(recorder.count, countBeforeCacheHit)
    }

    func test_fetchVideos_returnsBaseVideosWhenYouTubeMetadataFailsOrKeyMissing() async {
        let session = makeStubbedSession { request in
            let url = try XCTUnwrap(request.url)
            if url.host == "api.christinsong.app" {
                let body = """
                [{ "youtubeId": "R1NqFNjopsM", "url": "https://youtu.be/R1NqFNjopsM" }]
                """
                return (HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!, Data(body.utf8))
            }
            return (HTTPURLResponse(url: url, statusCode: 403, httpVersion: nil, headerFields: nil)!, Data())
        }

        let sut = HymnVideoService(session: session, apiKeyProvider: { "quota-exceeded-key" })
        let videos = await sut.fetchVideos(catalog: "shona", number: 22)

        XCTAssertEqual(videos.count, 1)
        XCTAssertEqual(videos[0].youtubeId, "R1NqFNjopsM")
        XCTAssertNil(videos[0].title)
    }

    func test_fetchVideos_doesNotCallYouTubeAPIWhenContentAPIReturnsEmptyOr404() async {
        let recorder = RequestRecorder()
        let session = makeStubbedSession { request in
            recorder.record(request)
            let url = try XCTUnwrap(request.url)
            if url.path.contains("/999/") {
                return (HTTPURLResponse(url: url, statusCode: 404, httpVersion: nil, headerFields: nil)!, Data())
            }
            return (HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!, Data("[]".utf8))
        }

        let sut = HymnVideoService(session: session, apiKeyProvider: { "test-api-key" })
        let emptyResult = await sut.fetchVideos(catalog: "english", number: 1)
        let notFoundResult = await sut.fetchVideos(catalog: "english", number: 999)

        XCTAssertTrue(emptyResult.isEmpty)
        XCTAssertTrue(notFoundResult.isEmpty)
        XCTAssertEqual(recorder.requests.filter { $0.url?.host == "www.googleapis.com" }.count, 0)
    }

    // MARK: - AdaptivePresentationMediaLayout Tests (iPhone, iPad & iPhone Duo)

    func test_calculateMediaPanes_withoutVideo_usesFullBoundsForPager() {
        let size = CGSize(width: 393, height: 710)
        let panes = AdaptivePresentationMediaLayout<EmptyView, EmptyView>.calculateMediaPanes(
            containerSize: size,
            hasVideo: false
        )
        XCTAssertNil(panes.video)
        XCTAssertEqual(panes.pager, CGRect(origin: .zero, size: size))
    }

    func test_calculateMediaPanes_iPhonePortrait_stacksVideoAbovePager() {
        let size = CGSize(width: 393, height: 710)
        let panes = AdaptivePresentationMediaLayout<EmptyView, EmptyView>.calculateMediaPanes(
            containerSize: size,
            hasVideo: true
        )
        let video = try? XCTUnwrap(panes.video)
        XCTAssertNotNil(video)
        XCTAssertFalse(panes.isSideBySide)
        XCTAssertEqual(video?.minY, 0)
        XCTAssertEqual(video?.width, 393)
        XCTAssertGreaterThanOrEqual(panes.pager.height, 450)
        XCTAssertGreaterThan(panes.pager.minY, video?.maxY ?? 0)
    }

    func test_calculateMediaPanes_iPhoneLandscape_placesVideoBesidePager() {
        let size = CGSize(width: 780, height: 290)
        let panes = AdaptivePresentationMediaLayout<EmptyView, EmptyView>.calculateMediaPanes(
            containerSize: size,
            hasVideo: true
        )
        let video = try? XCTUnwrap(panes.video)
        XCTAssertNotNil(video)
        XCTAssertTrue(panes.isSideBySide)
        XCTAssertEqual(video?.minX, 0)
        XCTAssertEqual(video?.height, 290)
        XCTAssertGreaterThan(panes.pager.minX, video?.maxX ?? 0)
        XCTAssertGreaterThanOrEqual(panes.pager.width, 400)
    }

    func test_calculateMediaPanes_iPhoneDuoClosedPortrait_stacksCleanlyWithReadableLyricsHeight() {
        // iPhone Duo Closed (466 x 678 pt full screen -> ~466 x 540 pt after top/bottom bars)
        let size = CGSize(width: 466, height: 540)
        let panes = AdaptivePresentationMediaLayout<EmptyView, EmptyView>.calculateMediaPanes(
            containerSize: size,
            hasVideo: true
        )
        let video = try? XCTUnwrap(panes.video)
        XCTAssertNotNil(video)
        XCTAssertFalse(panes.isSideBySide)
        XCTAssertLessThanOrEqual(video?.height ?? 0, (540 * 0.42).rounded())
        XCTAssertGreaterThanOrEqual(panes.pager.height, 290)
    }

    func test_calculateMediaPanes_iPhoneDuoClosedLandscape_switchesToSideBySide() {
        // iPhone Duo Closed rotated (678 x 466 pt full screen -> ~678 x 350 pt content area)
        let size = CGSize(width: 678, height: 350)
        let panes = AdaptivePresentationMediaLayout<EmptyView, EmptyView>.calculateMediaPanes(
            containerSize: size,
            hasVideo: true
        )
        XCTAssertNotNil(panes.video)
        XCTAssertTrue(panes.isSideBySide)
        XCTAssertGreaterThanOrEqual(panes.pager.width, 370)
    }

    func test_calculateMediaPanes_iPhoneDuoOpenWide_splitsAcrossCenterFoldWithoutCrossingCrease() {
        // iPhone Duo Open unfolded (951 x 669 pt full screen -> ~951 x 535 pt content area; center fold at x = 475.5)
        let size = CGSize(width: 951, height: 535)
        let centerFoldX = size.width / 2.0
        let panes = AdaptivePresentationMediaLayout<EmptyView, EmptyView>.calculateMediaPanes(
            containerSize: size,
            hasVideo: true
        )
        let video = try? XCTUnwrap(panes.video)
        XCTAssertNotNil(video)
        XCTAssertTrue(panes.isSideBySide)
        XCTAssertLessThanOrEqual(video?.maxX ?? .infinity, centerFoldX - 9.5)
        XCTAssertGreaterThanOrEqual(panes.pager.minX, centerFoldX + 9.5)
        XCTAssertEqual(video?.width, panes.pager.width)
    }

    func test_calculateMediaPanes_iPhoneDuoOpenRotatedPortrait_stacksVideoInUpperHalf() {
        // iPhone Duo Open rotated 90° (669 x 951 pt full screen -> ~669 x 813 pt content area)
        let size = CGSize(width: 669, height: 813)
        let panes = AdaptivePresentationMediaLayout<EmptyView, EmptyView>.calculateMediaPanes(
            containerSize: size,
            hasVideo: true
        )
        let video = try? XCTUnwrap(panes.video)
        XCTAssertNotNil(video)
        XCTAssertFalse(panes.isSideBySide)
        XCTAssertLessThan(video?.maxY ?? .infinity, size.height / 2.0)
        XCTAssertGreaterThanOrEqual(panes.pager.height, 480)
    }

    // MARK: - Test Helpers

    private func makeStubbedSession(
        handler: @escaping @Sendable (URLRequest) throws -> (HTTPURLResponse, Data)
    ) -> URLSession {
        let token = UUID().uuidString
        StubURLProtocol.register(token: token, handler: handler)
        addTeardownBlock {
            StubURLProtocol.unregister(token: token)
        }

        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        config.httpAdditionalHeaders = ["X-Stub-Token": token]
        return URLSession(configuration: config)
    }
}

import SwiftUI

private final class RequestRecorder: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [URLRequest] = []

    func record(_ request: URLRequest) {
        lock.lock()
        storage.append(request)
        lock.unlock()
    }

    var requests: [URLRequest] {
        lock.lock()
        defer { lock.unlock() }
        return storage
    }

    var count: Int {
        requests.count
    }
}

private final class StubURLProtocol: URLProtocol {
    typealias Handler = @Sendable (URLRequest) throws -> (HTTPURLResponse, Data)

    private static let lock = NSLock()
    private static var handlers: [String: Handler] = [:]

    static func register(token: String, handler: @escaping Handler) {
        lock.lock()
        handlers[token] = handler
        lock.unlock()
    }

    static func unregister(token: String) {
        lock.lock()
        handlers.removeValue(forKey: token)
        lock.unlock()
    }

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        let token = request.value(forHTTPHeaderField: "X-Stub-Token") ?? ""
        Self.lock.lock()
        let handler = Self.handlers[token]
        Self.lock.unlock()

        guard let handler else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }

        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}
