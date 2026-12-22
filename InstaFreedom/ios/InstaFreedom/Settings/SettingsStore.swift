//
//  SettingsStore.swift
//  InstaFreedom
//
//  User preferences and settings persistence.
//

import Foundation
import SwiftUI
import Combine

@MainActor
final class SettingsStore: ObservableObject {
    static let shared = SettingsStore()

    // MARK: - Published Settings

    @AppStorage("colorScheme") var colorSchemeRaw: String = "system" {
        didSet { objectWillChange.send() }
    }

    @AppStorage("blockReels") var blockReels: Bool = true {
        didSet { notifyFilterChange() }
    }

    @AppStorage("blockSuggestedPosts") var blockSuggestedPosts: Bool = true {
        didSet { notifyFilterChange() }
    }

    @AppStorage("blockAds") var blockAds: Bool = true {
        didSet { notifyFilterChange() }
    }

    @AppStorage("blockExploreReels") var blockExploreReels: Bool = true {
        didSet { notifyFilterChange() }
    }

    @AppStorage("allowlistedAccounts") var allowlistedAccountsRaw: String = "neptunia24heren1,dames1neptunia24,deduifmodesneek" {
        didSet { notifyFilterChange() }
    }

    @AppStorage("customCSS") var customCSS: String = "" {
        didSet { notifyFilterChange() }
    }

    @AppStorage("autoRefreshInterval") var autoRefreshInterval: Int = 0 // 0 = disabled

    // MARK: - Computed Properties

    var colorScheme: ColorScheme? {
        switch colorSchemeRaw {
        case "light": return .light
        case "dark": return .dark
        default: return nil // system
        }
    }

    var allowlistedAccounts: [String] {
        allowlistedAccountsRaw
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
            .filter { !$0.isEmpty }
    }

    var hasCustomFilters: Bool {
        !customCSS.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    // MARK: - Filter Change Notification

    private let filterChangeSubject = PassthroughSubject<Void, Never>()
    var filterChangePublisher: AnyPublisher<Void, Never> {
        filterChangeSubject.eraseToAnyPublisher()
    }

    private func notifyFilterChange() {
        filterChangeSubject.send()
    }

    // MARK: - Actions

    func addAllowlistedAccount(_ username: String) {
        var accounts = allowlistedAccounts
        let cleaned = username.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !cleaned.isEmpty && !accounts.contains(cleaned) {
            accounts.append(cleaned)
            allowlistedAccountsRaw = accounts.joined(separator: ",")
        }
    }

    func removeAllowlistedAccount(_ username: String) {
        var accounts = allowlistedAccounts
        accounts.removeAll { $0 == username.lowercased() }
        allowlistedAccountsRaw = accounts.joined(separator: ",")
    }

    func resetToDefaults() {
        colorSchemeRaw = "system"
        blockReels = true
        blockSuggestedPosts = true
        blockAds = true
        blockExploreReels = true
        allowlistedAccountsRaw = "neptunia24heren1,dames1neptunia24,deduifmodesneek"
        customCSS = ""
        autoRefreshInterval = 0
    }
}