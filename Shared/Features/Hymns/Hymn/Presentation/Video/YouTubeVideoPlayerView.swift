//
//  YouTubeVideoPlayerView.swift
//  ChristInSong
//

import SwiftUI
import WebKit

enum YouTubePlayerFailure: Equatable {
    case invalidRequest
    case videoNotFound
    case embeddingDisabled
    case playbackError
    case initializationTimeout
    case unknown

    static func from(errorCode: Int) -> YouTubePlayerFailure {
        switch errorCode {
        case 2:
            return .invalidRequest
        case 5:
            return .playbackError
        case 100:
            return .videoNotFound
        case 101, 150, 153:
            return .embeddingDisabled
        default:
            return .unknown
        }
    }

    var canRetry: Bool {
        switch self {
        case .invalidRequest, .videoNotFound, .embeddingDisabled:
            return false
        case .playbackError, .initializationTimeout, .unknown:
            return true
        }
    }

    var localizedKey: String {
        switch self {
        case .invalidRequest:
            return "Presentation.Video.Error.InvalidRequest"
        case .videoNotFound:
            return "Presentation.Video.Error.NotFound"
        case .embeddingDisabled:
            return "Presentation.Video.Error.EmbeddingDisabled"
        case .playbackError:
            return "Presentation.Video.Error.Playback"
        case .initializationTimeout:
            return "Presentation.Video.Error.Timeout"
        case .unknown:
            return "Presentation.Video.Error.Unknown"
        }
    }
}

struct YouTubeVideoPlayerView: View {
    @Environment(\.openURL) private var openURL
    @Environment(\.dsFontDesign) private var fontDesign

    let videoId: String
    var accentTint: Color = .white
    var onPlaybackStarted: (() -> Void)? = nil

    @State private var attempt: Int = 0
    @State private var isReady: Bool = false
    @State private var failure: YouTubePlayerFailure? = nil

    private static let initializationTimeoutNanoseconds: UInt64 = 20_000_000_000
    private static let playerSurface = Color(red: 16 / 255, green: 21 / 255, blue: 16 / 255)

    private var trimmedVideoId: String {
        videoId.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var isValidVideoId: Bool {
        let id = trimmedVideoId
        guard (6...20).contains(id.count) else { return false }
        return id.unicodeScalars.allSatisfy { scalar in
            CharacterSet.alphanumerics.contains(scalar) || scalar == "_" || scalar == "-"
        }
    }

    private var isPreview: Bool {
        ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
    }

    var body: some View {
        if !trimmedVideoId.isEmpty {
            ZStack {
                Self.playerSurface

                if isPreview {
                    previewPlaceholder
                } else if !isValidVideoId {
                    errorOverlay(for: .invalidRequest)
                } else if let currentFailure = failure {
                    errorOverlay(for: currentFailure)
                } else {
                    YouTubeWebViewRepresentable(
                        videoId: trimmedVideoId,
                        attempt: attempt,
                        onReady: {
                            isReady = true
                            failure = nil
                        },
                        onError: { mappedFailure in
                            failure = mappedFailure
                        },
                        onPlaying: {
                            onPlaybackStarted?()
                        },
                        onOpenExternalURL: { externalURL in
                            openURL(externalURL)
                        }
                    )

                    if !isReady {
                        ProgressView()
                            .tint(.white)
                            .controlSize(.regular)
                    }
                }
            }
            .onChange(of: trimmedVideoId) { _, _ in
                isReady = false
                failure = nil
            }
            .task(id: "\(trimmedVideoId):\(attempt)") {
                guard !isPreview, isValidVideoId else { return }
                try? await Task.sleep(nanoseconds: Self.initializationTimeoutNanoseconds)
                guard !Task.isCancelled else { return }
                if !isReady && failure == nil {
                    failure = .initializationTimeout
                }
            }
        }
    }

    private var previewPlaceholder: some View {
        ZStack {
            Color(red: 38 / 255, green: 59 / 255, blue: 44 / 255)
            Text("▶  YouTube video")
                .font(DS.Typography.cardTitle(fontDesign))
                .foregroundStyle(Color.white)
        }
    }

    @ViewBuilder
    private func errorOverlay(for currentFailure: YouTubePlayerFailure) -> some View {
        VStack(spacing: 12) {
            Text(LocalizedStringKey(currentFailure.localizedKey))
                .font(DS.Typography.subheadline(fontDesign, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.92))
                .multilineTextAlignment(.center)

            HStack(spacing: 12) {
                if currentFailure.canRetry {
                    Button {
                        HapticsManager.instance.trigger(.light)
                        isReady = false
                        failure = nil
                        attempt += 1
                    } label: {
                        Text(LocalizedStringKey("Presentation.Video.Retry"))
                            .font(DS.Typography.footnote(fontDesign, weight: .semibold))
                            .foregroundStyle(Color.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(
                                Capsule()
                                    .fill(Color.white.opacity(0.14))
                            )
                    }
                    .buttonStyle(.plain)
                }

                if currentFailure != .invalidRequest,
                   let watchURL = URL(string: "https://www.youtube.com/watch?v=\(trimmedVideoId)") {
                    Button {
                        HapticsManager.instance.trigger(.light)
                        openURL(watchURL)
                    } label: {
                        Text(LocalizedStringKey("Presentation.Video.OpenYouTube"))
                            .font(DS.Typography.footnote(fontDesign, weight: .semibold))
                            .foregroundStyle(accentTint)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(
                                Capsule()
                                    .fill(accentTint.opacity(0.18))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
    }
}

// MARK: - Weak Script Message Proxy (Prevents WKUserContentController Retain Cycles)

private final class WeakScriptMessageHandler: NSObject, WKScriptMessageHandler {
    weak var delegate: WKScriptMessageHandler?

    init(delegate: WKScriptMessageHandler) {
        self.delegate = delegate
    }

    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {
        delegate?.userContentController(userContentController, didReceive: message)
    }
}

// MARK: - Shared Coordinator & HTML Builder

private final class YouTubeWebCoordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
    static let bridgeName = "youtubeBridge"
    static let embedOrigin = "https://www.christinsong.app"
    static let embedBaseURL = URL(string: embedOrigin)!

    var loadedVideoId: String = ""
    var loadedAttempt: Int = -1
    var isPlayerReady: Bool = false

    var onReady: () -> Void
    var onError: (YouTubePlayerFailure) -> Void
    var onPlaying: () -> Void
    var onOpenExternalURL: (URL) -> Void

    init(
        onReady: @escaping () -> Void,
        onError: @escaping (YouTubePlayerFailure) -> Void,
        onPlaying: @escaping () -> Void,
        onOpenExternalURL: @escaping (URL) -> Void
    ) {
        self.onReady = onReady
        self.onError = onError
        self.onPlaying = onPlaying
        self.onOpenExternalURL = onOpenExternalURL
    }

    func loadOrUpdate(in webView: WKWebView, videoId: String, attempt: Int) {
        if loadedAttempt != attempt {
            loadedAttempt = attempt
            loadedVideoId = videoId
            isPlayerReady = false
            webView.loadHTMLString(Self.makeEmbedHTML(videoId: videoId), baseURL: Self.embedBaseURL)
            return
        }

        if loadedVideoId != videoId {
            loadedVideoId = videoId
            if isPlayerReady {
                webView.evaluateJavaScript("window.cueHymnVideo('\(videoId)');", completionHandler: nil)
                onReady()
            } else {
                webView.loadHTMLString(Self.makeEmbedHTML(videoId: videoId), baseURL: Self.embedBaseURL)
            }
        }
    }

    static func tearDown(_ webView: WKWebView) {
        webView.stopLoading()
        webView.configuration.userContentController.removeScriptMessageHandler(forName: bridgeName)
        webView.navigationDelegate = nil
        webView.loadHTMLString("", baseURL: nil)
    }

    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {
        guard message.name == Self.bridgeName,
              let payload = message.body as? [String: Any],
              let eventType = payload["type"] as? String else {
            return
        }

        switch eventType {
        case "ready":
            isPlayerReady = true
            onReady()
        case "playing":
            onPlaying()
        case "error":
            if let code = payload["code"] as? Int {
                onError(YouTubePlayerFailure.from(errorCode: code))
            } else {
                onError(.initializationTimeout)
            }
        default:
            break
        }
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.cancel)
            return
        }

        // Allow our baseURL HTML load and internal about/data URLs
        if url.absoluteString.hasPrefix(Self.embedOrigin) ||
            url.scheme == "about" ||
            url.scheme == "data" {
            decisionHandler(.allow)
            return
        }

        // If user clicked an external link (e.g. "Watch on YouTube" logo), open externally
        if navigationAction.navigationType == .linkActivated {
            onOpenExternalURL(url)
            decisionHandler(.cancel)
            return
        }

        // Allow YouTube iframe & media subframe loads; block unexpected main-frame navigations
        if navigationAction.targetFrame?.isMainFrame == true {
            onOpenExternalURL(url)
            decisionHandler(.cancel)
            return
        }

        decisionHandler(.allow)
    }

    static func makeWebViewConfiguration(coordinator: YouTubeWebCoordinator) -> WKWebViewConfiguration {
        let config = WKWebViewConfiguration()
        let contentController = WKUserContentController()
        contentController.add(
            WeakScriptMessageHandler(delegate: coordinator),
            name: bridgeName
        )
        config.userContentController = contentController
        config.mediaTypesRequiringUserActionForPlayback = []

        #if os(iOS)
        config.allowsInlineMediaPlayback = true
        config.allowsAirPlayForMediaPlayback = true
        config.allowsPictureInPictureMediaPlayback = true
        #endif

        return config
    }

    static func makeEmbedHTML(videoId: String) -> String {
        """
        <!DOCTYPE html>
        <html>
        <head>
          <meta charset="utf-8">
          <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
          <meta name="referrer" content="strict-origin-when-cross-origin">
          <style>
            * { margin: 0; padding: 0; box-sizing: border-box; }
            html, body {
              width: 100%;
              height: 100%;
              background-color: #101510;
              overflow: hidden;
              -webkit-user-select: none;
            }
            #player {
              position: fixed;
              inset: 0;
              width: 100%;
              height: 100%;
              border: 0;
            }
          </style>
        </head>
        <body>
          <div id="player"></div>
          <script>
            var ytPlayer = null;
            var pendingVideoId = "\(videoId)";

            function postBridge(payload) {
              if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.\(bridgeName)) {
                window.webkit.messageHandlers.\(bridgeName).postMessage(payload);
              }
            }

            window.cueHymnVideo = function(nextId) {
              pendingVideoId = nextId;
              if (ytPlayer && typeof ytPlayer.cueVideoById === "function") {
                ytPlayer.cueVideoById(nextId, 0);
              }
            };

            function onYouTubeIframeAPIReady() {
              ytPlayer = new YT.Player('player', {
                width: '100%',
                height: '100%',
                playerVars: {
                  'playsinline': 1,
                  'controls': 1,
                  'rel': 0,
                  'iv_load_policy': 3,
                  'modestbranding': 1,
                  'origin': '\(embedOrigin)',
                  'widget_referrer': '\(embedOrigin)'
                },
                events: {
                  'onReady': function(event) {
                    event.target.cueVideoById(pendingVideoId, 0);
                    postBridge({ type: 'ready' });
                  },
                  'onStateChange': function(event) {
                    if (event.data === YT.PlayerState.PLAYING) {
                      postBridge({ type: 'playing' });
                    }
                  },
                  'onError': function(event) {
                    postBridge({ type: 'error', code: Number(event.data) });
                  }
                }
              });
            }
          </script>
          <script src="https://www.youtube.com/iframe_api" onerror="postBridge({ type: 'error' })"></script>
        </body>
        </html>
        """
    }
}

// MARK: - Platform View Representable

#if canImport(UIKit)
private struct YouTubeWebViewRepresentable: UIViewRepresentable {
    let videoId: String
    let attempt: Int
    let onReady: () -> Void
    let onError: (YouTubePlayerFailure) -> Void
    let onPlaying: () -> Void
    let onOpenExternalURL: (URL) -> Void

    func makeCoordinator() -> YouTubeWebCoordinator {
        YouTubeWebCoordinator(
            onReady: onReady,
            onError: onError,
            onPlaying: onPlaying,
            onOpenExternalURL: onOpenExternalURL
        )
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = YouTubeWebCoordinator.makeWebViewConfiguration(coordinator: context.coordinator)
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 16 / 255, green: 21 / 255, blue: 16 / 255, alpha: 1)
        webView.scrollView.backgroundColor = webView.backgroundColor
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        context.coordinator.loadOrUpdate(in: webView, videoId: videoId, attempt: attempt)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.onReady = onReady
        context.coordinator.onError = onError
        context.coordinator.onPlaying = onPlaying
        context.coordinator.onOpenExternalURL = onOpenExternalURL
        context.coordinator.loadOrUpdate(in: webView, videoId: videoId, attempt: attempt)
    }

    static func dismantleUIView(_ webView: WKWebView, coordinator: YouTubeWebCoordinator) {
        YouTubeWebCoordinator.tearDown(webView)
    }
}
#elseif canImport(AppKit)
private struct YouTubeWebViewRepresentable: NSViewRepresentable {
    let videoId: String
    let attempt: Int
    let onReady: () -> Void
    let onError: (YouTubePlayerFailure) -> Void
    let onPlaying: () -> Void
    let onOpenExternalURL: (URL) -> Void

    func makeCoordinator() -> YouTubeWebCoordinator {
        YouTubeWebCoordinator(
            onReady: onReady,
            onError: onError,
            onPlaying: onPlaying,
            onOpenExternalURL: onOpenExternalURL
        )
    }

    func makeNSView(context: Context) -> WKWebView {
        let config = YouTubeWebCoordinator.makeWebViewConfiguration(coordinator: context.coordinator)
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.setValue(false, forKey: "drawsBackground")
        context.coordinator.loadOrUpdate(in: webView, videoId: videoId, attempt: attempt)
        return webView
    }

    func updateNSView(_ webView: WKWebView, context: Context) {
        context.coordinator.onReady = onReady
        context.coordinator.onError = onError
        context.coordinator.onPlaying = onPlaying
        context.coordinator.onOpenExternalURL = onOpenExternalURL
        context.coordinator.loadOrUpdate(in: webView, videoId: videoId, attempt: attempt)
    }

    static func dismantleNSView(_ webView: WKWebView, coordinator: YouTubeWebCoordinator) {
        YouTubeWebCoordinator.tearDown(webView)
    }
}
#endif
