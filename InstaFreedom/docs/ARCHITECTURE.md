# Architecture Documentation

## Overview

InstaFreedom is a native iOS application that provides an Instagram experience without Reels (short-form video content), except for user-specified allowlisted accounts. The app uses a `WKWebView` to load Instagram's mobile website and injects JavaScript/CSS to filter out unwanted content.

## Core Components

### 1. App Entry Point (`InstaFreedomApp.swift`)
- SwiftUI `@main` entry point
- Initializes global `AppState` and `SettingsStore` as environment objects
- Manages app-level state (loading, errors, current URL)

### 2. State Management

#### `AppState` (ObservableObject)
- Global app state: loading status, current URL, errors
- Contains hardcoded default allowlist: `neptunia24heren1`, `dames1neptunia24`, `deduifmodesneek`
- Provides `isAllowlisted(username)` helper

#### `SettingsStore` (ObservableObject)
- Persists user preferences via `@AppStorage`
- Publishes changes via `filterChangePublisher` (Combine)
- Settings:
  - `colorScheme`: system/light/dark
  - `blockReels`: global Reels blocking
  - `blockSuggestedPosts`: hide suggested content
  - `blockAds`: hide sponsored content
  - `blockExploreReels`: hide Reels in Explore tab
  - `allowlistedAccounts`: comma-separated usernames
  - `customCSS`: user-defined CSS injection
  - `autoRefreshInterval`: auto-refresh timer (minutes)

### 3. WebView Layer

#### `WebView` (UIViewRepresentable)
- Bridges SwiftUI ↔ WKWebView
- Creates `FilteredWebView` with custom configuration
- Coordinates navigation delegate, UI delegate
- Handles filter updates via `Coordinator`

#### `FilteredWebView` (WKWebView subclass)
- Custom User-Agent for mobile Instagram
- Isolated `WKWebsiteDataStore` for cookie persistence
- Disables automatic window opening

#### `WebViewRepresentable` (BrowserView's internal)
- More feature-complete WKWebView wrapper
- KVO observers for: `canGoBack`, `canGoForward`, `estimatedProgress`, `url`
- Injects filters on `didFinish` navigation
- Handles navigation policy via `NavigationHandler`

### 4. Filtering Engine (`ContentFilter.swift`)

#### JavaScript Filter Generation
`makeFilterScript(settings, appState)` generates a self-executing function that:

1. **Configuration**: Reads allowlist, filter toggles from settings
2. **Context Detection**: `checkAllowlistContext()` checks:
   - Profile header username
   - URL pathname (`/username/` or `/username/reels/`)
3. **Hiding Functions**:
   - `hideReelsTab()`: Navigation bar Reels links
   - `hideFeedReels()`: Feed articles with video/Reel links
   - `hideExploreReels()`: Explore grid Reel links
   - `hideSuggestedReels()`: "Suggested Reels" sections
   - `hideProfileReelsTab()`: Profile page Reels tab
4. **Click Interception**: Captures clicks on `/reels/` links
5. **MutationObserver**: Watches for dynamic content (infinite scroll)
6. **SPA Navigation Handling**: `pushState`/`replaceState`/`popstate` listeners

#### CSS Injection
`makeCSSInjectionScript(settings)` generates CSS rules for:
- Reels tab hiding
- Explore Reels links
- Suggested posts sections
- Sponsored content
- User custom CSS

#### Content Rule List (Optional)
`makeContentRuleListJSON(settings)` creates WKContentRuleList JSON for URL-based blocking (not currently used, but available for optimization).

### 5. Navigation Handling (`NavigationHandler.swift`)

`decidePolicy(for:settings:appState:)` intercepts navigation:
- Allows non-Instagram URLs
- Allows essential paths (login, API, static assets)
- Blocks `/reels/` URLs unless allowlisted
- Blocks `/explore/reels` if enabled
- Blocks tracking/advertising URLs

### 6. Views

#### `ContentView` (Main Tab View)
- 4 tabs: Home, Explore, Reels (limited), Profile
- Toolbar with settings, refresh, navigation menu
- Listens for filter changes, posts notifications

#### `BrowserView` (WebView + Toolbar)
- `WebViewRepresentable` with bottom toolbar
- Back/Forward/Refresh/Home/Share buttons
- Progress bar during loading
- Handles notifications: refresh, filter changes, deep links

#### `ReelsView` (Allowlisted Reels Only)
- Shows allowlisted accounts with "View Reels" buttons
- Explains Reels limitation

#### `SettingsView` (Preferences)
- Appearance, Filters, Allowlist management
- Custom CSS editor, Debug tools
- Export/Import settings, Reset to defaults

## Data Flow

```
User Action (Settings toggle)
        ↓
SettingsStore @AppStorage updates
        ↓
filterChangePublisher emits
        ↓
ContentView / BrowserView receive notification
        ↓
WebViewRepresentable.Coordinator.injectFilters()
        ↓
WKUserScript added to WKUserContentController
        ↓
JavaScript executes in WebView context
        ↓
DOM elements hidden / navigation blocked
```

## Security Considerations

1. **No Credential Storage**: Never stores Instagram passwords
2. **Isolated Cookies**: Uses default `WKWebsiteDataStore` (sandboxed)
3. **No External Requests**: All filtering client-side
4. **No Analytics**: No tracking, no third-party SDKs
5. **HTTPS Only**: ATS configured for Instagram domains only

## Extensibility Points

1. **New Filters**: Add hiding functions in `ContentFilter.makeFilterScript()`
2. **New Allowlist Sources**: Modify `AppState.allowlistedAccounts` or `SettingsStore.allowlistedAccounts`
3. **Custom Navigation**: Extend `NavigationHandler.decidePolicy()`
4. **UI Themes**: Add to `SettingsStore.colorScheme`
5. **Export/Import**: `SettingsExport` codable struct

## Known Limitations

1. **DOM Fragility**: Instagram changes selectors frequently
2. **No Native API**: Relies on web scraping approach
3. **Login Persistence**: Cookies may expire, requiring re-login
4. **7-Day Limit**: Free Apple account requires weekly refresh via AltStore
5. **No Push Notifications**: WebView doesn't support APNs
6. **Limited Background**: iOS suspends WebView in background

## Future Improvements

- [ ] WKContentRuleList for faster URL blocking
- [ ] Background app refresh for session keep-alive
- [ ] Share extension for opening Instagram links in app
- [ ] Widget for quick allowlist toggle
- [ ] iCloud sync for settings across devices
- [ ] Automated selector testing via CI