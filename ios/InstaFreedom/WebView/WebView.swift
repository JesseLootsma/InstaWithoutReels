//
//  WebView.swift
//  InstaFreedom
//
//  WKWebView wrapper for Instagram mobile website with content filtering.
//

import SwiftUI
import WebKit
import Combine

struct WebView: UIViewRepresentable {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var settings: SettingsStore

    let initialURL: URL
    let onNavigationAction: (WKNavigationAction) -> WKNavigationActionPolicy
    let onLoadError: (Error) -> Void
    let onLoadFinish: (URL?) -> Void

    init(
        initialURL: URL = URL(string: "https://www.instagram.com/")!,
        onNavigationAction: @escaping (WKNavigationAction) -> WKNavigationActionPolicy = { _ in .allow },
        onLoadError: @escaping (Error) -> Void = { _ in },
        onLoadFinish: @escaping (URL?) -> Void = { _ in }
    ) {
        self.initialURL = initialURL
        self.onNavigationAction = onNavigationAction
        self.onLoadError = onLoadError
        self.onLoadFinish = onLoadFinish
    }

    func makeUIView(context: Context) -> WKWebView {
        let webView = ConfiguredWebView(frame: .zero, settings: settings, appState: appState)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        webView.allowsLinkPreview = false

        // Load initial URL
        let request = URLRequest(url: initialURL, cachePolicy: .returnCacheDataElseLoad)
        webView.load(request)

        context.coordinator.webView = webView
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        // Inject updated filters when settings change
        if context.coordinator.needsFilterUpdate {
            context.coordinator.injectFilters(into: webView)
            context.coordinator.needsFilterUpdate = false
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(
            onNavigationAction: onNavigationAction,
            onLoadError: onLoadError,
            onLoadFinish: onLoadFinish
        )
    }

    // MARK: - Coordinator

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        weak var webView: WKWebView?
        let onNavigationAction: (WKNavigationAction) -> WKNavigationActionPolicy
        let onLoadError: (Error) -> Void
        let onLoadFinish: (URL?) -> Void

        var needsFilterUpdate = false
        private var filterCancellable: AnyCancellable?

        init(
            onNavigationAction: @escaping (WKNavigationAction) -> WKNavigationActionPolicy,
            onLoadError: @escaping (Error) -> Void,
            onLoadFinish: @escaping (URL?) -> Void
        ) {
            self.onNavigationAction = onNavigationAction
            self.onLoadError = onLoadError
            self.onLoadFinish = onLoadFinish
        }

        func setFilterUpdatePublisher(_ publisher: AnyPublisher<Void, Never>) {
            filterCancellable = publisher.sink { [weak self] _ in
                self?.needsFilterUpdate = true
                if let webView = self?.webView {
                    self?.injectFilters(into: webView)
                    self?.needsFilterUpdate = false
                }
            }
        }

        // MARK: - Navigation Delegate

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            let policy = onNavigationAction(navigationAction)
            decisionHandler(policy)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            onLoadError(error)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            onLoadFinish(webView.url)
            injectFilters(into: webView)
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            onLoadError(error)
        }

        // MARK: - UI Delegate (for link previews, etc.)

        func webView(_ webView: WKWebView, contextMenuConfigurationForElement elementInfo: WKContextMenuElementInfo, completionHandler: @escaping (UIContextMenuConfiguration?) -> Void) {
            // Disable context menu for cleaner experience
            completionHandler(nil)
        }

        // MARK: - Filter Injection

        func injectFilters(into webView: WKWebView) {
            let filterScript = ContentFilter.makeFilterScript(settings: SettingsStore.shared, appState: nil)
            let userScript = WKUserScript(source: filterScript, injectionTime: .atDocumentEnd, forMainFrameOnly: false)
            webView.configuration.userContentController.addUserScript(userScript)

            // Also inject CSS via JavaScript for immediate effect
            let cssScript = ContentFilter.makeCSSInjectionScript(settings: SettingsStore.shared)
            webView.evaluateJavaScript(cssScript) { _, error in
                if let error = error {
                    print("CSS injection error: \(error)")
                }
            }
        }
    }
}

/// Custom WKWebView subclass for additional configuration
final class ConfiguredWebView: WKWebView {
    init(frame: CGRect, settings: SettingsStore, appState: AppState) {
        let config = Self.makeConfiguration(settings: settings)
        super.init(frame: frame, configuration: config)

        // Additional configuration
        self.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"

        // Disable selection for cleaner feel
        self.configuration.preferences.javaScriptCanOpenWindowsAutomatically = false
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    static func makeConfiguration(settings: SettingsStore) -> WKWebViewConfiguration {
        let config = WKWebViewConfiguration()

        // Website data store (isolated cookies)
        config.websiteDataStore = WKWebsiteDataStore.default()

        // User content controller for script injection
        let controller = WKUserContentController()
        config.userContentController = controller

        // Preferences
        config.preferences.javaScriptEnabled = true
        config.preferences.javaScriptCanOpenWindowsAutomatically = false

        // Media playback
        config.mediaTypesRequiringUserActionForPlayback = []

        // Process pool for better memory management
        config.processPool = WKProcessPool()

        return config
    }
}