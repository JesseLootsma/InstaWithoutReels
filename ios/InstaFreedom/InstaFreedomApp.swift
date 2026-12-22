//
//  InstaFreedomApp.swift
//  InstaFreedom
//
//  Instagram client without Reels - except for allowlisted accounts.
//

import SwiftUI

@main
struct InstaFreedomApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var settings = SettingsStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .environmentObject(settings)
                .preferredColorScheme(settings.colorScheme)
        }
    }
}

/// Global app state
@MainActor
final class AppState: ObservableObject {
    @Published var isLoading = false
    @Published var currentURL: URL?
    @Published var errorMessage: String?
    @Published var showSettings = false

    /// Allowlisted accounts that CAN show Reels
    let allowlistedAccounts = [
        "neptunia24heren1",
        "dames1neptunia24",
        "deduifmodesneek"
    ]

    /// Check if a username is in the allowlist
    func isAllowlisted(_ username: String) -> Bool {
        allowlistedAccounts.contains { username.localizedCaseInsensitiveContains($0) }
    }
}