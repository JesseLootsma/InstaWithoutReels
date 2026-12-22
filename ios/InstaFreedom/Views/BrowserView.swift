//
//  BrowserView.swift
//  InstaFreedom
//
//  Main browser view with WKWebView and navigation controls.
//

import SwiftUI
import WebKit
import Combine

struct BrowserView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var settings: SettingsStore

    let initialPath: String

    @State private var webView: WKWebView?
    @State private var canGoBack = false
    @State private var canGoForward = false
    @State private var isLoading = false
    @State private var progress: Double = 0
    @State private var currentURL: URL?
    @State private var showURLBar = false

    // For handling external navigation requests
    @State private var pendingNavigation: URL?

    init(initialPath: String = "/") {
        self.initialPath = initialPath
    }

    var body: some View {
        ZStack(alignment: .top) {
            // WebView
            WebViewRepresentable(
                initialURL: URL(string: "https://www.instagram.com\(initialPath)")!,
                webView: $webView,
                canGoBack: $canGoBack,
                canGoForward: $canGoForward,
                isLoading: $isLoading,
                progress: $progress,
                currentURL: $currentURL,
                pendingNavigation: $pendingNavigation
            )
            .ignoresSafeArea(edges: .bottom)

            // Progress bar
            if isLoading && progress < 1.0 {
                ProgressView(value: progress)
                    .progressViewStyle(.linear)
                    .tint(.blue)
                    .frame(height: 2)
                    .animation(.easeInOut(duration: 0.2), value: progress)
            }

            // Bottom toolbar
            VStack {
                Spacer()
                bottomToolbar
            }
        }
        .onAppear {
            setupNotifications()
        }
        .onDisappear {
            removeNotifications()
        }
        .alert("Navigation Blocked", isPresented: .constant(pendingNavigation != nil)) {
            Button("OK") { pendingNavigation = nil }
        } message: {
            if let url = pendingNavigation {
                Text("Navigation to Reels was blocked:\n\(url.absoluteString)")
            }
        }
    }

    // MARK: - Bottom Toolbar

    private var bottomToolbar: some View {
        HStack(spacing: 0) {
            // Back
            Button {
                webView?.goBack()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 20, weight: .medium))
                    .frame(width: 44, height: 44)
            }
            .disabled(!canGoBack)

            Spacer()

            // Forward
            Button {
                webView?.goForward()
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 20, weight: .medium))
                    .frame(width: 44, height: 44)
            }
            .disabled(!canGoForward)

            Spacer()

            // Refresh
            Button {
                if isLoading {
                    webView?.stopLoading()
                } else {
                    webView?.reload()
                }
            } label: {
                Image(systemName: isLoading ? "xmark.circle.fill" : "arrow.clockwise")
                    .font(.system(size: 22, weight: .medium))
                    .frame(width: 44, height: 44)
            }

            Spacer()

            // Home
            Button {
                webView?.load(URLRequest(url: URL(string: "https://www.instagram.com/")!))
            } label: {
                Image(systemName: "house.fill")
                    .font(.system(size: 22, weight: .medium))
                    .frame(width: 44, height: 44)
            }

            Spacer()

            // Share / More
            Menu {
                Button("Open in Safari") {
                    if let url = currentURL {
                        UIApplication.shared.open(url)
                    }
                }
                Button("Copy Link") {
                    if let url = currentURL {
                        UIPasteboard.general.string = url.absoluteString
                    }
                }
                Divider()
                Toggle("Block Reels", isOn: $settings.blockReels)
                Toggle("Block Suggested Posts", isOn: $settings.blockSuggestedPosts)
                Toggle("Block Ads", isOn: $settings.blockAds)
                Toggle("Block Explore Reels", isOn: $settings.blockExploreReels)
            } label: {
                Image(systemName: "ellipsis.circle.fill")
                    .font(.system(size: 22, weight: .medium))
                    .frame(width: 44, height: 44)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 8)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
        .shadow(radius: 2)
    }

    // MARK: - Notification Handling

    private func setupNotifications() {
        NotificationCenter.default.addObserver(
            forName: .refreshWebView,
            object: nil,
            queue: .main
        ) { _ in
            webView?.reload()
        }

        NotificationCenter.default.addObserver(
            forName: .filtersChanged,
            object: nil,
            queue: .main
        ) { _ in
            // Trigger filter re-injection
            if let webView = webView {
                injectFilters(into: webView)
            }
        }

        NotificationCenter.default.addObserver(
            forName: .navigateToURL,
            object: nil,
            queue: .main
        ) { notification in
            if let url = notification.object as? URL {
                webView?.load(URLRequest(url: url))
            }
        }
    }

    private func removeNotifications() {
        NotificationCenter.default.removeObserver(self)
    }

    private func injectFilters(into webView: WKWebView) {
        let filterScript = ContentFilter.makeFilterScript(settings: settings, appState: appState)
        let userScript = WKUserScript(source: filterScript, injectionTime: .atDocumentEnd, forMainFrameOnly: false)
        webView.configuration.userContentController.addUserScript(userScript)

        let cssScript = ContentFilter.makeCSSInjectionScript(settings: settings)
        webView.evaluateJavaScript(cssScript)
    }
}

// MARK: - WebView Representable

struct WebViewRepresentable: UIViewRepresentable {
    let initialURL: URL
    @Binding var webView: WKWebView?
    @Binding var canGoBack: Bool
    @Binding var canGoForward: Bool
    @Binding var isLoading: Bool
    @Binding var progress: Double
    @Binding var currentURL: URL?
    @Binding var pendingNavigation: URL?

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = WKWebsiteDataStore.default()
        config.preferences.javaScriptEnabled = true
        config.mediaTypesRequiringUserActionForPlayback = []

        let controller = WKUserContentController()
        config.userContentController = controller

        let webView = FilteredWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        webView.addObserver(context.coordinator, forKeyPath: "canGoBack", options: .new, context: nil)
        webView.addObserver(context.coordinator, forKeyPath: "canGoForward", options: .new, context: nil)
        webView.addObserver(context.coordinator, forKeyPath: "estimatedProgress", options: .new, context: nil)
        webView.addObserver(context.coordinator, forKeyPath: "url", options: .new, context: nil)

        let request = URLRequest(url: initialURL, cachePolicy: .returnCacheDataElseLoad)
        webView.load(request)

        DispatchQueue.main.async {
            self.webView = webView
        }

        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    static func dismantleUIView(_ webView: WKWebView, coordinator: Coordinator) {
        webView.removeObserver(coordinator, forKeyPath: "canGoBack")
        webView.removeObserver(coordinator, forKeyPath: "canGoForward")
        webView.removeObserver(coordinator, forKeyPath: "estimatedProgress")
        webView.removeObserver(coordinator, forKeyPath: "url")
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        var parent: WebViewRepresentable
        private var progressObservation: NSKeyValueObservation?
        private var urlObservation: NSKeyValueObservation?

        init(_ parent: WebViewRepresentable) {
            self.parent = parent
        }

        // MARK: - WKNavigationDelegate

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            let settings = SettingsStore.shared
            let appState = AppState()

            // Check if it's a main frame navigation
            if navigationAction.targetFrame?.isMainFrame == true {
                let policy = NavigationHandler.decidePolicy(
                    for: navigationAction,
                    settings: settings,
                    appState: appState
                )

                if policy == .cancel {
                    // Show blocked alert
                    DispatchQueue.main.async {
                        self.parent.pendingNavigation = navigationAction.request.url
                    }
                }

                decisionHandler(policy)
                return
            }

            decisionHandler(.allow)
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            DispatchQueue.main.async {
                self.parent.isLoading = true
                self.parent.progress = 0
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            DispatchQueue.main.async {
                self.parent.isLoading = false
                self.parent.progress = 1.0
                self.parent.currentURL = webView.url

                // Inject filters after load
                self.injectFilters(into: webView)
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            DispatchQueue.main.async {
                self.parent.isLoading = false
                self.parent.progress = 0
            }
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            DispatchQueue.main.async {
                self.parent.isLoading = false
                self.parent.progress = 0
            }
        }

        // MARK: - KVO for progress, canGoBack, canGoForward, url

        override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {
            guard let webView = object as? WKWebView else { return }

            DispatchQueue.main.async {
                switch keyPath {
                case "estimatedProgress":
                    self.parent.progress = webView.estimatedProgress
                case "canGoBack":
                    self.parent.canGoBack = webView.canGoBack
                case "canGoForward":
                    self.parent.canGoForward = webView.canGoForward
                case "url":
                    self.parent.currentURL = webView.url
                default:
                    break
                }
            }
        }

        // MARK: - Filter Injection

        private func injectFilters(into webView: WKWebView) {
            let settings = SettingsStore.shared
            let filterScript = ContentFilter.makeFilterScript(settings: settings, appState: nil)
            let userScript = WKUserScript(source: filterScript, injectionTime: .atDocumentEnd, forMainFrameOnly: false)

            // Remove existing InstaFreedom scripts
            webView.configuration.userContentController.removeAllUserScripts()
            webView.configuration.userContentController.addUserScript(userScript)

            // Inject CSS
            let cssScript = ContentFilter.makeCSSInjectionScript(settings: settings)
            webView.evaluateJavaScript(cssScript)
        }
    }
}

// MARK: - FilteredWebView

final class FilteredWebView: WKWebView {
    override init(frame: CGRect, configuration: WKWebViewConfiguration) {
        super.init(frame: frame, configuration: configuration)
        self.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}