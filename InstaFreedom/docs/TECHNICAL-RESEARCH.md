# Technical Research: Instagram Reels Blocking on iOS

## Executive Summary

This document summarizes the research behind InstaFreedom's approach to blocking Instagram Reels on iOS using WKWebView with JavaScript/CSS injection. The approach is based on proven patterns used by existing apps (Dull, IGImproved, InstaReelBlocker).

## Approach Comparison

| Method | Pros | Cons | Used By |
|--------|------|------|---------|
| **WKWebView + JS/CSS Injection** | Full control, native UI, no jailbreak, App Store compliant | DOM fragility, maintenance burden | **InstaFreedom**, Dull, IGImproved |
| Safari Content Blocker | System-level, performs well | Limited to CSS, no JS logic, no allowlist logic | 1Blocker, Ka-Block! |
| Private API / Jailbreak | Complete control | Not App Store compliant, unstable | N/A |
| Native API (Official) | Stable, supported | Instagram Graph API doesn't support feed filtering | N/A |

## WKWebView Injection Techniques

### 1. WKUserScript Injection
```swift
let script = WKUserScript(source: jsCode, injectionTime: .atDocumentEnd, forMainFrameOnly: false)
webView.configuration.userContentController.addUserScript(userScript)
```
- **Timing**: `.atDocumentStart` (before DOM), `.atDocumentEnd` (after DOM ready)
- **Scope**: `forMainFrameOnly: false` catches iframes
- **Persistence**: Scripts persist across navigations unless removed

### 2. CSS Injection via JavaScript
```javascript
const style = document.createElement('style');
style.textContent = `css rules here`;
document.head.appendChild(style);
```
- Immediate effect on existing elements
- Works with MutationObserver for new elements
- Can be toggled without page reload

### 3. WKContentRuleList (URL Filtering)
```swift
WKContentRuleListStore.default().compileContentRuleList(forIdentifier: "blocker", encodedContentRuleList: jsonData) { list, error in
    webView.configuration.userContentController.add(list)
}
```
- Native performance, compiled to bytecode
- Limited to URL patterns, no DOM inspection
- Good for blocking tracking/ad domains

## Instagram DOM Analysis (2024)

### Key Selectors (Subject to Change)

#### Navigation
```css
/* Bottom tab bar Reels icon */
nav a[href*="/reels/"]
[role="tablist"] a[href*="/reels/"]

/* Profile tabs */
[role="tablist"] a[href*="/reels/"]
```

#### Feed
```css
/* Articles containing Reels */
article:has(video)
article:has([data-testid="video-player"])
article:has(a[href*="/reels/"])

/* Reel indicator in feed */
article a[href*="/reels/"]:closest(article)
```

#### Explore
```css
/* Explore grid Reels */
[role="feed"] a[href*="/reels/"]
.x1lliihq a[href*="/reels/"]
div[data-testid="explore-grid"] a[href*="/reels/"]
```

#### Ads/Sponsored
```css
[data-testid="sponsored-label"]
[data-testid="sponsored-badge"]
article:has-text("Sponsored")
```

### Detection Strategies

| Strategy | Reliability | Performance |
|----------|-------------|-------------|
| CSS `:has()` selector | High (modern WebKit) | Excellent |
| JS `querySelectorAll` + iteration | High | Good |
| MutationObserver | Essential for dynamic content | Good (debounced) |
| IntersectionObserver | Good for lazy-loaded | Good |

## Allowlist Implementation

### Challenge
Allow specific accounts' Reels while blocking others.

### Solution
1. **Context Detection**: Check current page URL and profile header
2. **Conditional Hiding**: Skip hiding if `isAllowlistedContext === true`
3. **Link Allowance**: Check `href` for allowlisted username before blocking

```javascript
const ALLOWLIST = ['neptunia24heren1', 'dames1neptunia24', 'deduifmodesneek'];

function isAllowedReelsURL(href) {
    return ALLOWLIST.some(allowed => href.includes(`/${allowed}/reels/`));
}

function checkAllowlistContext() {
    // Check URL: /username/ or /username/reels/
    // Check profile header text content
    // Set global isAllowlistedContext flag
}
```

## Navigation Interception

### WKNavigationDelegate
```swift
func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
    if let url = navigationAction.request.url {
        if url.path.contains("/reels/") && !isAllowlisted(url) {
            decisionHandler(.cancel)
            return
        }
    }
    decisionHandler(.allow)
}
```

### JavaScript Click Interception (Backup)
```javascript
document.addEventListener('click', (e) => {
    const link = e.target.closest('a[href*="/reels/"]');
    if (link && !isAllowedReelsURL(link.href)) {
        e.preventDefault();
        e.stopPropagation();
    }
}, true); // Capture phase
```

## Dynamic Content Handling

Instagram uses infinite scroll and SPA navigation.

### MutationObserver
```javascript
const observer = new MutationObserver((mutations) => {
    let shouldRecheck = false;
    for (const m of mutations) {
        if (m.addedNodes.length > 0) { shouldRecheck = true; break; }
    }
    if (shouldRecheck) {
        debouncedHideReels();
    }
});
observer.observe(document.body, { childList: true, subtree: true });
```

### SPA Navigation Detection
```javascript
// pushState/replaceState
const origPush = history.pushState;
history.pushState = function(...args) {
    origPush.apply(this, args);
    setTimeout(recheckFilters, 200);
};

// popstate (back button)
window.addEventListener('popstate', () => setTimeout(recheckFilters, 200));
```

## Build & Distribution

### GitHub Actions macOS Runners
- **Free**: Public repos get unlimited minutes
- **Private**: 2,000 minutes/month free (then paid)
- **Runner**: `macos-14` (Xcode 15.4)
- **Artifacts**: `.app` (simulator) or `.ipa` (device)

### Code Signing Options

| Method | Cost | Duration | Distribution |
|--------|------|----------|--------------|
| Free Apple ID (Development) | $0 | 7 days | Personal device via AltStore/Sideloadly |
| Apple Developer Program | $99/yr | 1 year | TestFlight, Ad Hoc, App Store |
| Enterprise | $299/yr | 1 year | Internal distribution only |

### AltStore Installation (Windows + Free Apple ID)
1. Install AltServer on Windows
2. Install iTunes (Apple version, not Microsoft Store)
3. Install iCloud for Windows
4. Connect iPhone via USB
5. AltStore → Install AltStore on device
6. Trust developer in Settings
7. AltStore → My Apps → + → Select .ipa
8. Refresh weekly (connect to PC, open AltStore)

## Maintenance Strategy

### Selector Updates
1. **Monitor**: Set up GitHub Action to run weekly
2. **Test**: Automated Playwright/Puppeteer tests against Instagram
3. **Alert**: Notify when selectors fail
4. **Update**: PR with new selectors

### Version Compatibility
- Target: iOS 17+ (95%+ adoption)
- WebKit: Version matches iOS version
- Swift: 5.9+ (Xcode 15+)

## References

### Projects Studied
1. **IGImproved** (DylanBabitch) - https://github.com/DylanBabitch/IGImproved
   - SwiftUI + WKWebView architecture
   - Filter categories: Reels, Explore, Ads, Suggested
   - Technical research document included

2. **InstaReelBlocker** (Jonas621) - https://github.com/Jonas621/InstaReelBlocker
   - Concrete Reels hiding implementation
   - MutationObserver for dynamic content
   - Navigation blocking

3. **Dull** - https://github.com/dull-app/dull
   - WKWebView + CSS/JS injection pattern
   - App Store published reference

### Apple Documentation
- [WKWebView](https://developer.apple.com/documentation/webkit/wkwebview)
- [WKUserScript](https://developer.apple.com/documentation/webkit/wkuserscript)
- [WKContentRuleList](https://developer.apple.com/documentation/webkit/wkcontentrulelist)
- [WKNavigationDelegate](https://developer.apple.com/documentation/webkit/wknavigationdelegate)
- [App Transport Security](https://developer.apple.com/documentation/bundleresources/information_property_list/nsapptransportsecurity)

### Web Standards
- [MutationObserver](https://developer.mozilla.org/en-US/docs/Web/API/MutationObserver)
- [CSS :has()](https://developer.mozilla.org/en-US/docs/Web/CSS/:has)
- [History API](https://developer.mozilla.org/en-US/docs/Web/API/History_API)