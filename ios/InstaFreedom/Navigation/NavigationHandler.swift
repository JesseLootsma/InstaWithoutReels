//
//  NavigationHandler.swift
//  InstaFreedom
//
//  URL interception and navigation logic for blocking Reels navigation.
//

import Foundation
import WebKit

@MainActor
struct NavigationHandler {
    static let allowlistedAccounts = [
        "neptunia24heren1",
        "dames1neptunia24",
        "deduifmodesneek"
    ]

    /// Decide navigation policy for a navigation action
    static func decidePolicy(
        for action: WKNavigationAction,
        settings: SettingsStore,
        appState: AppState
    ) -> WKNavigationActionPolicy {
        guard let url = action.request.url else { return .allow }

        let urlString = url.absoluteString.lowercased()
        let path = url.path.lowercased()

        // Always allow non-Instagram URLs (external links)
        if !urlString.contains("instagram.com") && !urlString.contains("instagr.am") {
            return .allow
        }

        // Allow login, auth, and essential endpoints
        if isEssentialPath(path) {
            return .allow
        }

        // Check if navigation is to a Reels URL
        if isReelsURL(path) {
            // Check if it's an allowlisted account's Reels
            if isAllowlistedReelsURL(path, allowlist: settings.allowlistedAccounts) {
                return .allow
            }

            // Block Reels navigation if setting enabled
            if settings.blockReels {
                print("[NavigationHandler] Blocked Reels navigation: \(urlString)")
                return .cancel
            }
        }

        // Block Explore Reels
        if settings.blockExploreReels && path.contains("/explore/reels") {
            print("[NavigationHandler] Blocked Explore Reels: \(urlString)")
            return .cancel
        }

        // Block ads/tracking
        if settings.blockAds && isTrackingURL(urlString) {
            print("[NavigationHandler] Blocked tracking: \(urlString)")
            return .cancel
        }

        return .allow
    }

    private static func isEssentialPath(_ path: String) -> Bool {
        let essentialPaths = [
            "/accounts/login",
            "/accounts/logout",
            "/accounts/onetap/",
            "/api/",
            "/graphql/",
            "/data/",
            "/static/",
            "/favicon.ico",
            "/robots.txt",
            "/legal/",
            "/privacy/",
            "/terms/",
            "/help/"
        ]

        return essentialPaths.contains { path.hasPrefix($0) }
    }

    private static func isReelsURL(_ path: String) -> Bool {
        return path.contains("/reels/") || path == "/reels" || path == "/reels/"
    }

    private static func isAllowlistedReelsURL(_ path: String, allowlist: [String]) -> Bool {
        for account in allowlist {
            let lowerAccount = account.lowercased()
            // Match /username/reels/ or /username/reels
            if path.hasPrefix("/\(lowerAccount)/reels/") || path == "/\(lowerAccount)/reels" {
                return true
            }
        }
        return false
    }

    private static func isTrackingURL(_ urlString: String) -> Bool {
        let trackingPatterns = [
            "facebook.com/tr",
            "connect.facebook.net",
            "google-analytics.com",
            "googletagmanager.com",
            "doubleclick.net",
            "adsystem",
            "/ads/",
            "/advertising/",
            "pixel.",
            "tracking.",
            "analytics."
        ]

        return trackingPatterns.contains { urlString.contains($0) }
    }

    /// Handle deep links (e.g., from Safari or other apps)
    static func handleDeepLink(_ url: URL, settings: SettingsStore) -> Bool {
        let path = url.path.lowercased()

        // Instagram app deep links
        if url.scheme == "instagram" {
            // Convert to web URL
            return false // Let system handle
        }

        // Web URLs to Instagram
        if url.host?.contains("instagram.com") == true || url.host?.contains("instagr.am") == true {
            if isReelsURL(path) && !isAllowlistedReelsURL(path, allowlist: settings.allowlistedAccounts) {
                if settings.blockReels {
                    return true // We'll handle it (show in app, but blocked)
                }
            }
        }

        return false
    }
}

/// Extension for easier use in WKNavigationDelegate
extension WKNavigationActionPolicy {
    static func from(_ allowed: Bool) -> WKNavigationActionPolicy {
        allowed ? .allow : .cancel
    }
}