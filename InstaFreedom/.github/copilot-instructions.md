# InstaFreedom - Copilot Instructions

## Project Goal
Build a native iOS Instagram client that removes short-form content (Reels) while retaining normal Instagram functionality. Allow specific accounts to still show Reels.

## Technology Stack
- Swift 5.9+
- SwiftUI
- WebKit / WKWebView
- JavaScript (injected via WKUserScript)
- CSS (injected via WKUserScript)
- GitHub Actions (macOS runners)
- Xcode 15+

## Architecture
- **App/** - App entry point, AppDelegate, SceneDelegate
- **Views/** - SwiftUI views (HomeView, BrowserView, SettingsView, NavigationView)
- **WebView/** - WKWebView wrapper, configuration, script management
- **Filtering/** - JavaScript/CSS filters, ContentFilter engine, allowlist management
- **Navigation/** - Custom navigation, URL interception, deep link handling
- **Settings/** - User preferences, allowlist management, filter toggles
- **Resources/** - Assets, JavaScript files, CSS files, configuration

## Core Features
1. **Hide Instagram Reels** - Global Reels blocking via DOM manipulation
2. **Allowlist** - Specific accounts can still show Reels: `neptunia24heren1`, `dames1neptunia24`, `deduifmodesneek`
3. **Preserve normal functionality** - Posts, Stories, DMs, Profiles, Explore (non-Reels)
4. **Dynamic content handling** - MutationObserver for infinite scroll
5. **URL interception** - Block navigation to Reels URLs
6. **Configurable filters** - User can toggle filters on/off

## Filtering Strategy
- **CSS-based hiding** - Fast, declarative, for static elements
- **JavaScript MutationObserver** - For dynamically loaded content
- **WKNavigationDelegate** - Intercept navigation to Reels URLs
- **WKContentRuleList** - For URL-based blocking (optional optimization)

## JavaScript Filter Requirements
```javascript
// 1. Hide Reels tab in navigation
// 2. Hide Reels in feed (articles with video/reel indicators)
// 3. Hide Reels in Explore
// 4. Hide "Suggested Reels" sections
// 5. Block navigation to /reels/ URLs
// 6. EXCEPT: Allow Reels from allowlisted accounts
```

## Allowlist Logic
- Check if current profile/page belongs to allowlisted account
- If yes, disable Reels hiding for that context
- Allowlist: `neptunia24heren1`, `dames1neptunia24`, `deduifmodesneek`

## Security Rules
- Never store Instagram passwords
- Never send session cookies to external servers
- Keep user sessions on-device only
- Never log sensitive Instagram content
- Do not implement unofficial authentication APIs
- Use WKWebsiteDataStore for isolated cookie storage

## Development Rules
- Write maintainable, modular Swift code
- Add documentation for complex filtering rules
- Include error handling and fallbacks
- Test JavaScript filters independently in browser console
- Support latest stable iOS version (iOS 17+)
- Keep app compatible with GitHub Actions builds
- Use async/await for modern Swift concurrency

## Instagram DOM Selectors (Reference)
*These change frequently - test regularly*
- Reels tab: `[href*="/reels/"]`, `a[href="/reels/"]`
- Feed Reels: `article video`, `article [data-testid="video-player"]`
- Explore Reels: `.x1lliihq video`, `[role="feed"] video`
- Profile tabs: `[role="tablist"] a[href*="/reels/"]`

## Important Notes
- Use existing open-source projects as references (IGImproved, InstaReelBlocker)
- Do not copy code without verifying its license (MIT preferred)
- Never assume Instagram's DOM structure is stable
- Plan for regular selector updates
- Test on real device, not just simulator