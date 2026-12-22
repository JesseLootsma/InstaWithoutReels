//
//  SettingsView.swift
//  InstaFreedom
//
//  Settings and preferences screen.
//

import SwiftUI
import MessageUI
import WebKit

struct SettingsView: View {
    @EnvironmentObject var settings: SettingsStore
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss

    @State private var newAllowlistAccount = ""
    @State private var showResetAlert = false
    @State private var showExportAlert = false
    @State private var mailResult: Result<MFMailComposeResult, Error>? = nil
    @State private var showMailView = false

    var body: some View {
        NavigationStack {
            Form {
                // MARK: - Appearance
                Section("Appearance") {
                    Picker("Color Scheme", selection: $settings.colorSchemeRaw) {
                        Text("System").tag("system")
                        Text("Light").tag("light")
                        Text("Dark").tag("dark")
                    }
                }

                // MARK: - Content Filters
                Section("Content Filters") {
                    Toggle("Block Reels", isOn: $settings.blockReels)
                        .help("Hide all Reels from feed, Explore, and profile tabs")

                    Toggle("Block Suggested Posts", isOn: $settings.blockSuggestedPosts)
                        .help("Hide 'Suggested for you' posts in feed")

                    Toggle("Block Ads / Sponsored", isOn: $settings.blockAds)
                        .help("Hide sponsored content and ads")

                    Toggle("Block Explore Reels", isOn: $settings.blockExploreReels)
                        .help("Hide Reels in the Explore tab")
                }

                // MARK: - Allowlisted Accounts
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Allowlisted Accounts")
                            .font(.headline)

                        Text("These accounts CAN show Reels. Their Reels will not be hidden.")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        ForEach(settings.allowlistedAccounts, id: \.self) { account in
                            HStack {
                                Image(systemName: "person.circle.fill")
                                    .foregroundStyle(.blue)
                                Text("@\(account)")
                                    .font(.body.monospaced())
                                Spacer()
                                Button(role: .destructive) {
                                    settings.removeAllowlistedAccount(account)
                                } label: {
                                    Image(systemName: "trash")
                                        .foregroundStyle(.red)
                                }
                            }
                        }

                        // Add new account
                        HStack {
                            TextField("Add account (e.g. username)", text: $newAllowlistAccount)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .onSubmit {
                                    addAccount()
                                }

                            Button("Add") {
                                addAccount()
                            }
                            .disabled(newAllowlistAccount.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                    }
                } header: {
                    Text("Allowlisted Accounts (\(settings.allowlistedAccounts.count))")
                } footer: {
                    Text("Reels from these accounts will still be visible. Default accounts are pre-configured.")
                }

                // MARK: - Advanced
                Section("Advanced") {
                    NavigationLink("Custom CSS") {
                        CustomCSSView()
                    }

                    NavigationLink("Debug Tools") {
                        DebugView()
                    }

                    Toggle("Auto Refresh (minutes)", isOn: Binding(
                        get: { settings.autoRefreshInterval > 0 },
                        set: { settings.autoRefreshInterval = $0 ? 5 : 0 }
                    ))
                    if settings.autoRefreshInterval > 0 {
                        Stepper("Interval: \(settings.autoRefreshInterval) min", value: $settings.autoRefreshInterval, in: 1...60)
                    }
                }

                // MARK: - About & Actions
                Section {
                    Button(role: .destructive) {
                        showResetAlert = true
                    } label: {
                        Label("Reset All Settings", systemImage: "arrow.counterclockwise")
                    }

                    Button {
                        showExportAlert = true
                    } label: {
                        Label("Export Settings", systemImage: "square.and.arrow.up")
                    }

                    Link("Report Issue / Feedback", destination: URL(string: "https://github.com/yourusername/InstaFreedom/issues")!)
                    Link("Privacy Policy", destination: URL(string: "https://github.com/yourusername/InstaFreedom/blob/main/PRIVACY.md")!)
                }

                // MARK: - Version Info
                Section {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("Build")
                        Spacer()
                        Text(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .alert("Reset All Settings?", isPresented: $showResetAlert) {
                Button("Reset", role: .destructive) { settings.resetToDefaults() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will restore all filters and allowlisted accounts to defaults.")
            }
            .alert("Export Settings", isPresented: $showExportAlert) {
                Button("Copy JSON") {
                    exportSettings()
                }
                Button("Email", action: { showMailView = true })
                Button("Cancel", role: .cancel) {}
            }
            .sheet(isPresented: $showMailView) {
                MailView(result: $mailResult)
            }
        }
    }

    private func addAccount() {
        let trimmed = newAllowlistAccount.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else { return }
        settings.addAllowlistedAccount(trimmed)
        newAllowlistAccount = ""
    }

    private func exportSettings() {
        let export = SettingsExport(
            colorScheme: settings.colorSchemeRaw,
            blockReels: settings.blockReels,
            blockSuggestedPosts: settings.blockSuggestedPosts,
            blockAds: settings.blockAds,
            blockExploreReels: settings.blockExploreReels,
            allowlistedAccounts: settings.allowlistedAccounts,
            customCSS: settings.customCSS,
            autoRefreshInterval: settings.autoRefreshInterval
        )

        if let data = try? JSONEncoder().encode(export),
           let json = String(data: data, encoding: .utf8) {
            UIPasteboard.general.string = json
        }
    }
}

// MARK: - Custom CSS View

struct CustomCSSView: View {
    @EnvironmentObject var settings: SettingsStore
    @Environment(\.dismiss) var dismiss

    @State private var customCSS: String = ""

    var body: some View {
        NavigationStack {
            VStack {
                TextEditor(text: $customCSS)
                    .font(.system(.body, design: .monospaced))
                    .padding(8)
                    .background(.regularMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.secondary.opacity(0.3), lineWidth: 1)
                    )

                Text("CSS will be injected into Instagram. Use with caution.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding()
            .navigationTitle("Custom CSS")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        settings.customCSS = customCSS
                        dismiss()
                    }
                }
            }
            .onAppear {
                customCSS = settings.customCSS
            }
        }
    }
}

// MARK: - Debug View

struct DebugView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var settings: SettingsStore

    var body: some View {
        List {
            Section("App State") {
                LabeledContent("Allowlisted Accounts", value: "\(appState.allowlistedAccounts.count)")
                LabeledContent("Current URL", value: appState.currentURL?.absoluteString ?? "none")
            }

            Section("Active Filters") {
                LabeledContent("Block Reels", value: settings.blockReels ? "On" : "Off")
                LabeledContent("Block Suggested", value: settings.blockSuggestedPosts ? "On" : "Off")
                LabeledContent("Block Ads", value: settings.blockAds ? "On" : "Off")
                LabeledContent("Block Explore Reels", value: settings.blockExploreReels ? "On" : "Off")
            }

            Section("Test Filter Injection") {
                Button("Re-inject Filters") {
                    NotificationCenter.default.post(name: .filtersChanged, object: nil)
                }
                Button("Clear Web Data") {
                    clearWebData()
                }
            }

            Section("Instagram Selectors (Reference)") {
                ForEach(selectorReference, id: \.self) { selector in
                    Text(selector)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("Debug")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func clearWebData() {
        let dataStore = WKWebsiteDataStore.default()
        dataStore.fetchDataRecords(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes()) { records in
            records.forEach { dataStore.removeData(ofTypes: $0.dataTypes, for: [$0], completionHandler: {}) }
        }
    }

    let selectorReference = [
        // Navigation
        "nav a[href*=\"/reels/\"]",
        "[role=\"tablist\"] a[href*=\"/reels/\"]",
        // Feed
        "article:has(video)",
        "article:has([data-testid=\"video-player\"])",
        "article:has(a[href*=\"/reels/\"])",
        // Explore
        "[role=\"feed\"] a[href*=\"/reels/\"]",
        ".x1lliihq a[href*=\"/reels/\"]",
        // Profile
        "[role=\"tab\"][href*=\"/reels/\"]",
        // Ads
        "[data-testid=\"sponsored-label\"]",
        "[data-testid=\"sponsored-badge\"]"
    ]
}

// MARK: - Settings Export Model

struct SettingsExport: Codable {
    let colorScheme: String
    let blockReels: Bool
    let blockSuggestedPosts: Bool
    let blockAds: Bool
    let blockExploreReels: Bool
    let allowlistedAccounts: [String]
    let customCSS: String
    let autoRefreshInterval: Int
}

// MARK: - Mail View (for feedback)

struct MailView: UIViewControllerRepresentable {
    @Binding var result: Result<MFMailComposeResult, Error>?
    @Environment(\.dismiss) var dismiss

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let composer = MFMailComposeViewController()
        composer.mailComposeDelegate = context.coordinator
        composer.setToRecipients(["feedback@instafreedom.app"])
        composer.setSubject("InstaFreedom Feedback")
        composer.setMessageBody("""
        Hi InstaFreedom Team,

        [Your feedback here]

        ---
        App Version: \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
        Build: \(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1")
        iOS: \(UIDevice.current.systemVersion)
        Device: \(UIDevice.current.model)
        """, isHTML: false)
        return composer
    }

    func updateUIViewController(_ uiViewController: MFMailComposeViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        let parent: MailView

        init(_ parent: MailView) {
            self.parent = parent
        }

        func mailComposeController(_ controller: MFMailComposeViewController, didFinishWith result: MFMailComposeResult, error: Error?) {
            if let error = error {
                parent.result = .failure(error)
            } else {
                parent.result = .success(result)
            }
            parent.dismiss()
        }
    }
}