//
//  SettingsView.swift
//  FoundationLab
//
//  Created by Rudrank Riyam on 6/15/25.
//

import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    private let issueURL = URL(
        string: "https://github.com/rudrankriyam/Foundation-Models-Framework-Lab/issues"
    )
    private let repositoryURL = URL(
        string: "https://github.com/rudrankriyam/Foundation-Models-Framework-Lab"
    )
    private let authorURL = URL(string: "https://x.com/rudrankriyam")

    var body: some View {
        Form {
            Section("About") {
                LabeledContent("Version", value: version)

                Text("Start with ready-made experiments, then configure, run, and inspect your own model sessions.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Section("Privacy") {
                NavigationLink {
                    PrivacyOverviewView()
                } label: {
                    Label("Privacy & Data", systemImage: "hand.raised")
                }
            }

            Section("Support") {
                if let issueURL {
                    Link(destination: issueURL) {
                        Label("Report a Bug or Request a Feature", systemImage: "exclamationmark.bubble")
                    }
                }

                if let repositoryURL {
                    Link(destination: repositoryURL) {
                        Label("Source Code & Documentation", systemImage: "book.closed")
                    }
                }

                if let authorURL {
                    Link(destination: authorURL) {
                        Label("Made by Rudrank Riyam", systemImage: "person.crop.circle")
                    }
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Settings")
#if !os(macOS)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done", action: dismiss.callAsFunction)
            }
        }
#endif
    }

    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? String(localized: "Unknown")
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
}
