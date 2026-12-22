//
//  ContentView.swift
//  InstaFreedom
//
//  Main app view with tab navigation.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var settings: SettingsStore

    @State private var selectedTab: Tab = .home
    @State private var showSettings = false

    var body: some View {
        TabView(selection: $selectedTab) {
            // Home / Feed
            NavigationStack {
                BrowserView()
                    .navigationTitle("Instagram")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .navigationBarLeading) {
                            Button {
                                showSettings = true
                            } label: {
                                Image(systemName: "gearshape.fill")
                                    .font(.system(size: 18))
                            }
                        }

                        ToolbarItem(placement: .navigationBarTrailing) {
                            Menu {
                                Button("Refresh") {
                                    NotificationCenter.default.post(name: .refreshWebView, object: nil)
                                }
                                Button("Go to Profile") {
                                    navigateToProfile()
                                }
                                Divider()
                                Toggle("Block Reels", isOn: $settings.blockReels)
                                Toggle("Block Suggested", isOn: $settings.blockSuggestedPosts)
                                Toggle("Block Ads", isOn: $settings.blockAds)
                            } label: {
                                Image(systemName: "ellipsis.circle.fill")
                                    .font(.system(size: 20))
                            }
                        }
                    }
            }
            .tabItem {
                Label("Home", systemImage: "house.fill")
            }
            .tag(Tab.home)

            // Search / Explore (filtered)
            NavigationStack {
                BrowserView(initialPath: "/explore/")
                    .navigationTitle("Explore")
                    .navigationBarTitleDisplayMode(.inline)
            }
            .tabItem {
                Label("Explore", systemImage: "magnifyingglass")
            }
            .tag(Tab.explore)

            // Reels tab - Redirects to allowlisted accounts or shows message
            NavigationStack {
                ReelsView()
                    .navigationTitle("Reels")
                    .navigationBarTitleDisplayMode(.inline)
            }
            .tabItem {
                Label("Reels", systemImage: "play.rectangle.fill")
            }
            .tag(Tab.reels)

            // Profile
            NavigationStack {
                BrowserView(initialPath: "/accounts/edit/")
                    .navigationTitle("Profile")
                    .navigationBarTitleDisplayMode(.inline)
            }
            .tabItem {
                Label("Profile", systemImage: "person.fill")
            }
            .tag(Tab.profile)
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .onReceive(settings.filterChangePublisher) { _ in
            // Filters changed, notify WebView to re-inject
            NotificationCenter.default.post(name: .filtersChanged, object: nil)
        }
    }

    private func navigateToProfile() {
        // Navigate to current user's profile
        NotificationCenter.default.post(name: .navigateToURL, object: URL(string: "https://www.instagram.com/accounts/edit/"))
    }
}

enum Tab: Hashable {
    case home, explore, reels, profile
}

// MARK: - Reels View (Allowlisted only)

struct ReelsView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var settings: SettingsStore

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "play.rectangle.on.rectangle.fill")
                .font(.system(size: 60))
                .foregroundStyle(.secondary)

            Text("Reels Limited")
                .font(.title2.bold())

            Text("Reels are hidden globally to prevent doomscrolling. You can still view Reels from your allowlisted accounts.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            if !settings.allowlistedAccounts.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Allowlisted Accounts:")
                        .font(.headline)

                    ForEach(settings.allowlistedAccounts, id: \.self) { account in
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                            Text("@\(account)")
                                .font(.body.monospaced())
                            Spacer()
                            Button {
                                openAccountReels(account)
                            } label: {
                                Text("View Reels")
                                    .font(.caption)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(.blue)
                                    .foregroundStyle(.white)
                                    .clipShape(Capsule())
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                .padding()
                .background(.regularMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .padding(.horizontal)
            }

            Spacer()
        }
        .padding()
    }

    private func openAccountReels(_ account: String) {
        let url = URL(string: "https://www.instagram.com/\(account)/reels/")!
        NotificationCenter.default.post(name: .navigateToURL, object: url)
        // Switch to home tab which has the browser
        // In a real app, you'd use a proper navigation coordinator
    }
}

// MARK: - Notifications

extension Notification.Name {
    static let refreshWebView = Notification.Name("refreshWebView")
    static let filtersChanged = Notification.Name("filtersChanged")
    static let navigateToURL = Notification.Name("navigateToURL")
}