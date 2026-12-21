import SwiftUI
import UIKit
import WebKit

private final class WeakMessageHandler: NSObject, WKScriptMessageHandler {
    weak var delegate: WKScriptMessageHandler?
    init(delegate: WKScriptMessageHandler) {
        self.delegate = delegate
    }
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        delegate?.userContentController(userContentController, didReceive: message)
    }
}

struct GeminiWebView: UIViewRepresentable {
    @ObservedObject var state: AppThemeState

    private static let geminiURL = URL(string: "https://gemini.google.com/app")!
    // Standard iOS Safari UA so Google Sign-In works cleanly without 403 disallowed_useragent
    private static let safariUA =
        "Mozilla/5.0 (iPhone; CPU iPhone OS 18_3 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.3 Mobile/15E148 Safari/604.1"

    func makeCoordinator() -> Coordinator {
        Coordinator(state: state)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []

        let ucc = WKUserContentController()
        let proxy = WeakMessageHandler(delegate: context.coordinator)
        ucc.add(proxy, name: "geminiTheme")
        ucc.add(proxy, name: "geminiHaptic")

        if let scriptURL = Bundle.main.url(forResource: "gemini-ascii-bundle", withExtension: "js"),
           let jsSource = try? String(contentsOf: scriptURL, encoding: .utf8) {
            let userScript = WKUserScript(
                source: jsSource,
                injectionTime: .atDocumentEnd,
                forMainFrameOnly: true
            )
            ucc.addUserScript(userScript)
        }
        config.userContentController = ucc

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.customUserAgent = Self.safariUA
        webView.allowsBackForwardNavigationGestures = true
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.backgroundColor = .clear
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.scrollView.keyboardDismissMode = .interactive
        webView.scrollView.bounces = true
        if #available(iOS 15.0, *) {
            webView.underPageBackgroundColor = .clear
        }

        context.coordinator.lastReloadToken = state.reloadToken
        webView.load(URLRequest(url: Self.geminiURL))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        if context.coordinator.lastReloadToken != state.reloadToken {
            context.coordinator.lastReloadToken = state.reloadToken
            webView.load(URLRequest(url: Self.geminiURL))
        }
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
        let state: AppThemeState
        var lastReloadToken: UUID = UUID()
        private let lightHaptic = UIImpactFeedbackGenerator(style: .light)
        private let mediumHaptic = UIImpactFeedbackGenerator(style: .medium)

        init(state: AppThemeState) {
            self.state = state
        }

        // MARK: - JS -> Native iOS Bridge
        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            if message.name == "geminiTheme", let dict = message.body as? [String: Any] {
                let bg = dict["bg"] as? String ?? "#0d1f57"
                let light = dict["light"] as? Bool ?? false
                DispatchQueue.main.async {
                    self.state.bgHex = bg
                    self.state.isLight = light
                }
            } else if message.name == "geminiHaptic" {
                let style = message.body as? String ?? "light"
                DispatchQueue.main.async {
                    if style == "medium" {
                        self.mediumHaptic.impactOccurred()
                    } else {
                        self.lightHaptic.impactOccurred()
                    }
                }
            }
        }

        // MARK: - Navigation & Google Sign-In Handling
        private func isInAppHost(_ host: String) -> Bool {
            let h = host.lowercased()
            let allowed = [
                "google.com", "googleusercontent.com", "gstatic.com",
                "googleapis.com", "youtube.com", "g.co", "goo.gl", "withgoogle.com"
            ]
            return allowed.contains { h == $0 || h.hasSuffix("." + $0) }
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            guard let url = navigationAction.request.url else {
                decisionHandler(.allow)
                return
            }
            let scheme = (url.scheme ?? "").lowercased()
            let host = (url.host ?? "").lowercased()

            // Block intrusive App Store redirects ("Open in Gemini App")
            if scheme == "itms-apps" || scheme == "itms-appss" || host.contains("apps.apple.com") || host.contains("app.link") || host.contains("onelink.me") {
                decisionHandler(.cancel)
                return
            }

            if scheme == "http" || scheme == "https" {
                // Keep all Google / Gemini / Auth pages inside the app
                if isInAppHost(host) || navigationAction.navigationType != .linkActivated {
                    decisionHandler(.allow)
                    return
                }
                // Open external web links from Gemini replies in iOS Safari
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
                return
            }

            decisionHandler(.allow)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            DispatchQueue.main.async {
                self.state.isLoading = false
                self.state.loadError = nil
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            handleError(error)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            handleError(error)
        }

        private func handleError(_ error: Error) {
            let ns = error as NSError
            if ns.code == NSURLErrorCancelled { return }
            DispatchQueue.main.async {
                self.state.isLoading = false
                self.state.loadError = error.localizedDescription
            }
        }

        // MARK: - Popups (Google OAuth / New Window) & Mic/Camera Permissions
        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            if let url = navigationAction.request.url {
                let host = (url.host ?? "").lowercased()
                if isInAppHost(host) {
                    webView.load(navigationAction.request)
                } else {
                    UIApplication.shared.open(url)
                }
            }
            return nil
        }

        @available(iOS 15.0, *)
        func webView(
            _ webView: WKWebView,
            requestMediaCapturePermissionFor origin: WKSecurityOrigin,
            initiatedByFrame frame: WKFrameInfo,
            type: WKMediaCaptureType,
            decisionHandler: @escaping (WKPermissionDecision) -> Void
        ) {
            if isInAppHost(origin.host) {
                decisionHandler(.grant)
            } else {
                decisionHandler(.prompt)
            }
        }
    }
}
