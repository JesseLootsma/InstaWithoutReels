//
//  ContentFilter.swift
//  InstaFreedom
//
//  JavaScript and CSS filters for blocking Reels while preserving allowlisted accounts.
//

import Foundation

enum ContentFilter {
    // MARK: - Allowlisted Accounts
    static let defaultAllowlist = [
        "neptunia24heren1",
        "dames1neptunia24",
        "deduifmodesneek"
    ]

    // MARK: - Main Filter Script Generation

    static func makeFilterScript(settings: SettingsStore, appState: AppState?) -> String {
        let allowlist = settings.allowlistedAccounts.isEmpty ? defaultAllowlist : settings.allowlistedAccounts
        let allowlistJSON = try! JSONEncoder().encode(allowlist)
        let allowlistString = String(data: allowlistJSON, encoding: .utf8) ?? "[]"

        return """
        (function() {
            'use strict';

            // Configuration
            const ALLOWLIST = \(allowlistString);
            const BLOCK_REELS = \(settings.blockReels ? "true" : "false");
            const BLOCK_SUGGESTED = \(settings.blockSuggestedPosts ? "true" : "false");
            const BLOCK_ADS = \(settings.blockAds ? "true" : "false");
            const BLOCK_EXPLORE_REELS = \(settings.blockExploreReels ? "true" : "false");

            // State
            let isAllowlistedContext = false;
            let currentUsername = null;
            let observer = null;

            // Utility: Check if current page is allowlisted
            function checkAllowlistContext() {
                // Check profile header username
                const profileHeader = document.querySelector('header [data-testid="profile-header"]') ||
                                    document.querySelector('header h2') ||
                                    document.querySelector('header [role="heading"]');

                if (profileHeader) {
                    const text = profileHeader.textContent?.toLowerCase() || '';
                    for (const allowed of ALLOWLIST) {
                        if (text.includes(allowed.toLowerCase())) {
                            isAllowlistedContext = true;
                            currentUsername = allowed;
                            console.log('[InstaFreedom] Allowlisted context detected:', allowed);
                            return true;
                        }
                    }
                }

                // Check URL for profile
                const urlMatch = window.location.pathname.match(/^\\/([^/]+)\\/?$/);
                if (urlMatch) {
                    const username = urlMatch[1].toLowerCase();
                    for (const allowed of ALLOWLIST) {
                        if (username === allowed.toLowerCase()) {
                            isAllowlistedContext = true;
                            currentUsername = allowed;
                            console.log('[InstaFreedom] Allowlisted profile URL:', allowed);
                            return true;
                        }
                    }
                }

                // Check for Reels page of allowlisted user
                const reelsMatch = window.location.pathname.match(/^\\/([^/]+)\\/reels\\//);
                if (reelsMatch) {
                    const username = reelsMatch[1].toLowerCase();
                    for (const allowed of ALLOWLIST) {
                        if (username === allowed.toLowerCase()) {
                            isAllowlistedContext = true;
                            currentUsername = allowed;
                            console.log('[InstaFreedom] Allowlisted Reels page:', allowed);
                            return true;
                        }
                    }
                }

                isAllowlistedContext = false;
                return false;
            }

            // Main hiding function
            function hideReels() {
                if (!BLOCK_REELS) return;
                if (isAllowlistedContext) return; // Don't hide on allowlisted profiles

                // 1. Hide Reels tab in navigation
                hideReelsTab();

                // 2. Hide Reels in feed
                hideFeedReels();

                // 3. Hide Reels in Explore
                if (BLOCK_EXPLORE_REELS) hideExploreReels();

                // 4. Hide suggested Reels sections
                hideSuggestedReels();

                // 5. Hide Reels in profile tabs
                hideProfileReelsTab();
            }

            function hideReelsTab() {
                // Navigation bar Reels tab
                const selectors = [
                    'a[href*="/reels/"]',
                    'a[href="/reels/"]',
                    '[role="tab"][href*="/reels/"]',
                    'nav a[href*="/reels/"]',
                    'a[href*="/explore/reels"]'
                ];

                for (const sel of selectors) {
                    const elements = document.querySelectorAll(sel);
                    elements.forEach(el => {
                        // Don't hide if it's a link TO an allowlisted user's reels
                        const href = el.getAttribute('href') || '';
                        let isAllowed = false;
                        for (const allowed of ALLOWLIST) {
                            if (href.includes('/' + allowed + '/reels/')) {
                                isAllowed = true;
                                break;
                            }
                        }
                        if (!isAllowed) {
                            hideElement(el);
                        }
                    });
                }
            }

            function hideFeedReels() {
                // Instagram feed articles that contain Reels/video content
                const feedSelectors = [
                    // Articles with video player (Reels in feed)
                    'article:has(video)',
                    'article:has([data-testid="video-player"])',
                    // Specific reel indicators
                    'article:has(a[href*="/reels/"])',
                    // Role-based
                    '[role="feed"] article:has(video)',
                ];

                for (const sel of feedSelectors) {
                    try {
                        const elements = document.querySelectorAll(sel);
                        elements.forEach(article => {
                            // Check if this is actually a Reel (not a regular video post)
                            const reelLink = article.querySelector('a[href*="/reels/"]');
                            const isReel = reelLink !== null;

                            if (isReel) {
                                // Check if it's from allowlisted account
                                let isAllowed = false;
                                const profileLink = article.querySelector('header a[href^="/"]');
                                if (profileLink) {
                                    const href = profileLink.getAttribute('href') || '';
                                    for (const allowed of ALLOWLIST) {
                                        if (href === '/' + allowed + '/' || href === '/' + allowed) {
                                            isAllowed = true;
                                            break;
                                        }
                                    }
                                }

                                if (!isAllowed) {
                                    hideElement(article);
                                }
                            }
                        });
                    } catch (e) {
                        // Invalid selector, skip
                    }
                }
            }

            function hideExploreReels() {
                // Explore page Reels
                const exploreSelectors = [
                    '[role="feed"] a[href*="/reels/"]',
                    '.x1lliihq a[href*="/reels/"]', // Explore grid items
                    'div[data-testid="explore-grid"] a[href*="/reels/"]'
                ];

                for (const sel of exploreSelectors) {
                    try {
                        const elements = document.querySelectorAll(sel);
                        elements.forEach(el => {
                            let isAllowed = false;
                            const href = el.getAttribute('href') || '';
                            for (const allowed of ALLOWLIST) {
                                if (href.includes('/' + allowed + '/reels/')) {
                                    isAllowed = true;
                                    break;
                                }
                            }
                            if (!isAllowed) {
                                hideElement(el.closest('div, article, a') || el);
                            }
                        });
                    } catch (e) {}
                }
            }

            function hideSuggestedReels() {
                // "Suggested Reels" / "Reels you might like" sections
                const suggestedSelectors = [
                    'section:has(h2:contains("Reels"))',
                    'section:has(h3:contains("Reels"))',
                    '[aria-label*="Reels" i]',
                    'div:has(> h2:contains("Suggested")):has(a[href*="/reels/"])'
                ];

                for (const sel of suggestedSelectors) {
                    try {
                        const elements = document.querySelectorAll(sel);
                        elements.forEach(el => hideElement(el));
                    } catch (e) {}
                }
            }

            function hideProfileReelsTab() {
                // Profile page Reels tab
                const tabs = document.querySelectorAll('[role="tablist"] a, [role="tab"]');
                tabs.forEach(tab => {
                    const text = (tab.textContent || '').toLowerCase();
                    const href = tab.getAttribute('href') || '';
                    if (text.includes('reels') || href.includes('/reels/')) {
                        // Only hide if NOT on allowlisted profile
                        if (!isAllowlistedContext) {
                            hideElement(tab);
                        }
                    }
                });
            }

            function hideElement(element) {
                if (!element || element.style.display === 'none') return;
                // Use data attribute to mark as hidden by us (for potential debug)
                element.dataset.instafreedomHidden = 'true';
                element.style.setProperty('display', 'none', 'important');
            }

            function showElement(element) {
                if (!element) return;
                delete element.dataset.instafreedomHidden;
                element.style.removeProperty('display');
            }

            // Block navigation to Reels URLs (handled by Swift WKNavigationDelegate primarily)
            // But we can also catch clicks here
            function interceptClicks() {
                document.addEventListener('click', (e) => {
                    const link = e.target.closest('a[href*="/reels/"]');
                    if (link && !isAllowlistedContext) {
                        const href = link.getAttribute('href') || '';
                        let isAllowed = false;
                        for (const allowed of ALLOWLIST) {
                            if (href.includes('/' + allowed + '/reels/')) {
                                isAllowed = true;
                                break;
                            }
                        }
                        if (!isAllowed) {
                            e.preventDefault();
                            e.stopPropagation();
                            console.log('[InstaFreedom] Blocked navigation to:', href);
                        }
                    }
                }, true);
            }

            // MutationObserver for dynamic content
            function setupObserver() {
                if (observer) observer.disconnect();

                observer = new MutationObserver((mutations) => {
                    let shouldRecheck = false;

                    for (const mutation of mutations) {
                        if (mutation.type === 'childList' && mutation.addedNodes.length > 0) {
                            shouldRecheck = true;
                            break;
                        }
                    }

                    if (shouldRecheck) {
                        // Debounce
                        clearTimeout(window.instafreedomDebounce);
                        window.instafreedomDebounce = setTimeout(() => {
                            checkAllowlistContext();
                            hideReels();
                        }, 100);
                    }
                });

                observer.observe(document.body, {
                    childList: true,
                    subtree: true
                });
            }

            // Initialization
            function init() {
                console.log('[InstaFreedom] Initializing filters...');
                checkAllowlistContext();
                hideReels();
                interceptClicks();
                setupObserver();

                // Re-check on URL change (SPA navigation)
                let lastUrl = location.href;
                new MutationObserver(() => {
                    const url = location.href;
                    if (url !== lastUrl) {
                        lastUrl = url;
                        setTimeout(() => {
                            checkAllowlistContext();
                            hideReels();
                        }, 200);
                    }
                }).observe(document, { subtree: true, childList: true });

                // Also listen for pushState/replaceState
                const originalPushState = history.pushState;
                const originalReplaceState = history.replaceState;
                history.pushState = function(...args) {
                    originalPushState.apply(this, args);
                    setTimeout(() => { checkAllowlistContext(); hideReels(); }, 200);
                };
                history.replaceState = function(...args) {
                    originalReplaceState.apply(this, args);
                    setTimeout(() => { checkAllowlistContext(); hideReels(); }, 200);
                };
                window.addEventListener('popstate', () => {
                    setTimeout(() => { checkAllowlistContext(); hideReels(); }, 200);
                });
            }

            // Run when DOM is ready
            if (document.readyState === 'loading') {
                document.addEventListener('DOMContentLoaded', init);
            } else {
                init();
            }

            // Expose for debugging
            window.instafreedom = {
                hideReels,
                checkAllowlistContext,
                getAllowlist: () => ALLOWLIST,
                isAllowlistedContext: () => isAllowlistedContext
            };
        })();
        """
    }

    // MARK: - CSS Injection Script

    static func makeCSSInjectionScript(settings: SettingsStore) -> String {
        var css = ""

        if settings.blockReels {
            css += """
            /* Hide Reels tab in bottom nav */
            a[href*="/reels/"]:not([href*="/neptunia24heren1/reels/"]):not([href*="/dames1neptunia24/reels/"]):not([href*="/deduifmodesneek/reels/"]),
            [role="tab"][href*="/reels/"]:not([href*="/neptunia24heren1/reels/"]):not([href*="/dames1neptunia24/reels/"]):not([href*="/deduifmodesneek/reels/"]) {
                display: none !important;
            }

            /* Hide Reels in profile tabs */
            [role="tablist"] a[href*="/reels/"] {
                display: none !important;
            }

            /* Hide Explore Reels links */
            a[href*="/explore/reels"] {
                display: none !important;
            }
            """
        }

        if settings.blockSuggestedPosts {
            css += """
            /* Hide suggested posts sections */
            section:has(h2:contains("Suggested")):has(a[href*="/reels/"]),
            [aria-label*="Suggested" i]:has(a[href*="/reels/"]) {
                display: none !important;
            }
            """
        }

        if settings.blockAds {
            css += """
            /* Hide sponsored/ads */
            article:has([data-testid="sponsored-label"]),
            [data-testid="sponsored-badge"],
            article:has-text("Sponsored") {
                display: none !important;
            }
            """
        }

        // Add custom CSS if any
        let customCSS = settings.customCSS.trimmingCharacters(in: .whitespacesAndNewlines)
        if !customCSS.isEmpty {
            css += "\n/* Custom User CSS */\n" + customCSS
        }

        // Escape for JavaScript string
        let escapedCSS = css
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "`", with: "\\`")
            .replacingOccurrences(of: "$", with: "\\$")
            .replacingOccurrences(of: "\n", with: "\\n")

        return """
        (function() {
            const style = document.createElement('style');
            style.id = 'instafreedom-css';
            style.textContent = `\` + "\(escapedCSS)" + "\`;
            document.head.appendChild(style);
        })();
        """
    }

    // MARK: - URL Filtering Rules (for WKContentRuleList)

    static func makeContentRuleListJSON(settings: SettingsStore) -> String {
        var rules: [[String: Any]] = []
        var triggerCount = 0

        if settings.blockReels {
            // Block navigation to /reels/ URLs (except allowlisted)
            let allowlist = settings.allowlistedAccounts.isEmpty ? defaultAllowlist : settings.allowlistedAccounts
            for account in allowlist {
                rules.append([
                    "trigger": ["url-filter": "/\(account)/reels/.*", "if-domain": ["instagram.com"]],
                    "action": ["type": "ignore-previous-rules"]
                ])
                triggerCount += 1
            }

            rules.append([
                "trigger": ["url-filter": ".*/reels/.*", "if-domain": ["instagram.com"]],
                "action": ["type": "block"]
            ])
            triggerCount += 1
        }

        if settings.blockAds {
            rules.append([
                "trigger": ["url-filter": ".*/ads/.*", "if-domain": ["instagram.com", "*.instagram.com"]],
                "action": ["type": "block"]
            ])
            triggerCount += 1
        }

        return try! JSONSerialization.data(withJSONObject: rules, options: []).base64EncodedString()
    }
}