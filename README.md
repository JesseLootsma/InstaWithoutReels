# InstaFreedom 🚫📹

> **Instagram without the doomscroll** — A native iOS client that hides Reels globally while preserving Reels from your chosen accounts.

![iOS](https://img.shields.io/badge/iOS-17.0+-blue.svg)
![Swift](https://img.shields.io/badge/Swift-5.9+-orange.svg)
![License](https://img.shields.io/badge/License-MIT-green.svg)
![Build](https://github.com/yourusername/InstaFreedom/workflows/iOS%20Build/badge.svg)

## ✨ Features

| Feature | Description |
|---------|-------------|
| 🚫 **Block Reels Globally** | Hides Reels tab, feed Reels, Explore Reels, profile Reels tab |
| ✅ **Allowlisted Accounts** | Reels from `neptunia24heren1`, `dames1neptunia24`, `deduifmodesneek` still visible |
| 🖼 **Preserve Normal Content** | Posts, Stories, DMs, Profiles, Explore (non-Reels) all work normally |
| 🎯 **Smart Filtering** | CSS + JavaScript + MutationObserver for dynamic content |
| 🔗 **Navigation Blocking** | WKNavigationDelegate intercepts `/reels/` URLs |
| ⚙️ **Configurable** | Toggle individual filters, add custom CSS, manage allowlist |
| 🔒 **Privacy First** | No tracking, no external servers, sessions stay on device |

## 📱 Screenshots

| Home Feed | Explore | Settings | Allowlisted Reels |
|-----------|---------|----------|-------------------|
| ![Home](docs/screenshots/home.png) | ![Explore](docs/screenshots/explore.png) | ![Settings](docs/screenshots/settings.png) | ![Reels](docs/screenshots/reels.png) |

## 🏗 Architecture

```
InstaFreedom/
├── .github/
│   ├── copilot-instructions.md    # AI coding guidelines
│   └── workflows/
│       └── ios-build.yml          # GitHub Actions macOS build
├── ios/
│   ├── InstaFreedom.xcodeproj/    # Xcode project
│   └── InstaFreedom/
│       ├── App/                   # App entry point
│       ├── Views/                 # SwiftUI views
│       │   ├── ContentView.swift  # Main tab navigation
│       │   ├── BrowserView.swift  # WKWebView wrapper
│       │   └── SettingsView.swift # Preferences
│       ├── WebView/               # WKWebView configuration
│       ├── Filtering/             # Content filtering engine
│       │   └── ContentFilter.swift # JS/CSS filter generation
│       ├── Navigation/            # URL interception
│       │   └── NavigationHandler.swift
│       ├── Settings/              # User preferences
│       │   └── SettingsStore.swift # @AppStorage wrapper
│       └── Resources/
│           └── Info.plist
└── docs/
    ├── ARCHITECTURE.md
    └── TECHNICAL-RESEARCH.md
```

## 🚀 Quick Start

### Prerequisites
- **Windows/Linux/macOS** for development (VS Code + GitHub Copilot)
- **GitHub Account** (for Actions builds)
- **Apple ID** (free, for code signing)
- **iPhone** (for testing)

### 1. Fork & Clone
```bash
git clone https://github.com/yourusername/InstaFreedom.git
cd InstaFreedom
```

### 2. Open in VS Code
```bash
code .
```
Install recommended extensions: `Swift`, `GitHub Copilot`, `GitHub Actions`

### 3. Configure GitHub Secrets
Go to **Settings → Secrets and variables → Actions** and add:

| Secret | Value | Required |
|--------|-------|----------|
| `APPLE_ID` | Your Apple ID email | ✅ For device builds |
| `APPLE_PASSWORD` | App-specific password | ✅ For device builds |
| `APPLE_TEAM_ID` | Your Team ID (from Apple Developer) | ✅ For device builds |
| `CERTIFICATE_P12_BASE64` | Base64 encoded .p12 cert | ⚠️ For distribution |
| `CERTIFICATE_PASSWORD` | .p12 password | ⚠️ For distribution |

> **App-specific password**: Create at [appleid.apple.com](https://appleid.apple.com) → Sign-In and Security → App-Specific Passwords

### 4. Trigger Build
1. Push to `main` branch **OR**
2. Go to **Actions → iOS Build → Run workflow**

### 5. Install on iPhone

#### Option A: Simulator Build (Free, No Signing)
- Download `InstaFreedom-simulator.zip` from Actions artifacts
- Unzip → Drag `InstaFreedom.app` into iOS Simulator

#### Option B: Device Build (Free Apple Account)
1. Download `InstaFreedom-ipa.zip` from Actions artifacts
2. Install [AltStore](https://altstore.io/) on Windows/macOS
3. Connect iPhone via USB
4. AltStore → My Apps → + → Select `.ipa`
5. Enter Apple ID credentials
6. On iPhone: **Settings → General → VPN & Device Management → Trust your Apple ID**

> ⚠️ Free Apple account: App expires in **7 days**. Refresh via AltStore (connect iPhone to PC, open AltStore, click "Refresh All").

#### Option C: TestFlight (Requires $99/yr Apple Developer Program)
- Enable in workflow for automatic TestFlight upload

## ⚙️ Configuration

### Allowlisted Accounts
Default: `neptunia24heren1`, `dames1neptunia24`, `deduifmodesneek`

Edit in **Settings → Allowlisted Accounts** or modify `SettingsStore.swift`:
```swift
@AppStorage("allowlistedAccounts") var allowlistedAccountsRaw: String = 
    "neptunia24heren1,dames1neptunia24,deduifmodesneek,youraccount"
```

### Filters
Toggle in Settings or modify defaults in `SettingsStore.swift`:
```swift
@AppStorage("blockReels") var blockReels: Bool = true
@AppStorage("blockSuggestedPosts") var blockSuggestedPosts: Bool = true
@AppStorage("blockAds") var blockAds: Bool = true
@AppStorage("blockExploreReels") var blockExploreReels: Bool = true
```

### Custom CSS
Add custom CSS in **Settings → Advanced → Custom CSS**:
```css
/* Hide specific elements */
.specific-class { display: none !important; }

/* Custom styling */
body { font-size: 16px; }
```

## 🔧 Development

### Project Structure
- **SwiftUI** for native UI
- **WKWebView** loads `m.instagram.com` / `instagram.com`
- **WKUserScript** injects JavaScript filters at `atDocumentEnd`
- **CSS Injection** via `evaluateJavaScript` for immediate effect
- **MutationObserver** handles infinite scroll / dynamic content
- **WKNavigationDelegate** blocks navigation to `/reels/` URLs

### Key Classes
| Class | Responsibility |
|-------|----------------|
| `ContentFilter` | Generates JS/CSS filter scripts |
| `NavigationHandler` | Decides navigation policy |
| `SettingsStore` | Persists user preferences |
| `FilteredWebView` | Custom WKWebView subclass |
| `BrowserView` | SwiftUI wrapper + toolbar |

### Testing Filters
The CI workflow builds Debug and Release simulator apps; the project does not yet have a unit-test target.

1. Open Instagram in Safari on macOS
2. Open Web Inspector (Develop menu)
3. Paste filter script from `ContentFilter.makeFilterScript()` into Console
4. Verify Reels are hidden, allowlisted accounts work

### Updating Selectors
Instagram changes DOM frequently. Check `ContentFilter.swift` selectors:
- Feed Reels: `article:has(video)`, `article:has(a[href*="/reels/"])`
- Explore: `[role="feed"] a[href*="/reels/"]`
- Navigation: `a[href*="/reels/"]`, `[role="tab"][href*="/reels/"]`
- Profile tabs: `[role="tablist"] a[href*="/reels/"]`

## 📦 Building Locally (macOS)

```bash
cd ios
xcodebuild -project InstaFreedom.xcodeproj \
  -scheme InstaFreedom \
  -configuration Release \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath build \
  clean build

# For device (requires signing)
xcodebuild -project InstaFreedom.xcodeproj \
  -scheme InstaFreedom \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath build/InstaFreedom.xcarchive \
  clean archive
```

## 🐛 Troubleshooting

| Issue | Solution |
|-------|----------|
| Build fails on GitHub Actions | Check macOS runner availability, Xcode version |
| App won't install on iPhone | Verify provisioning profile, trust developer in Settings |
| Reels not blocked | Check Instagram DOM changes, update selectors |
| Allowlisted account not working | Verify exact username match (case-insensitive) |
| White screen / login issues | Check `NSAppTransportSecurity` in Info.plist |
| Cookies not persisting | Ensure `WKWebsiteDataStore.default()` is used |

## 📚 References & Credits

Based on research from:
- **[IGImproved](https://github.com/DylanBabitch/IGImproved)** - SwiftUI + WKWebView Instagram client
- **[InstaReelBlocker](https://github.com/Jonas621/InstaReelBlocker)** - Reels filtering implementation
- **[Dull](https://github.com/dull-app/dull)** - WKWebView + CSS/JS injection pattern

## ⚖️ License

MIT License - see [LICENSE](LICENSE) for details.

## 🤝 Contributing

1. Fork the repo
2. Create feature branch (`git checkout -b feature/amazing-filter`)
3. Commit changes (`git commit -m 'Add amazing filter'`)
4. Push to branch (`git push origin feature/amazing-filter`)
5. Open Pull Request

## 📞 Support

- **Issues**: [GitHub Issues](https://github.com/yourusername/InstaFreedom/issues)
- **Discussions**: [GitHub Discussions](https://github.com/yourusername/InstaFreedom/discussions)

---

**Made with ❤️ to reclaim your attention from the algorithm.**