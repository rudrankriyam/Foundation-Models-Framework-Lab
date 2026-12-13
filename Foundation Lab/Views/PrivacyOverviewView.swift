//
//  PrivacyOverviewView.swift
//  FoundationLab
//

import SwiftUI

struct PrivacyOverviewView: View {
    private let supportURL = URL(
        string: "https://github.com/rudrankriyam/Foundation-Models-Framework-Lab/issues"
    )

    var body: some View {
        Form {
            Section("On-Device Processing") {
                Text(
                    """
                    Foundation Lab runs core Playground prompts, structured output, schemas, languages, and Health Chat \
                    locally on your device using Apple Intelligence and the Foundation Models framework.
                    """
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)

                Text("Foundation Lab does not track you, show ads, or operate developer-hosted backend servers.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Section("Optional Off-Device Services") {
                serviceRow(
                    title: String(localized: "Apple Private Cloud Compute"),
                    detail: String(
                        localized: "Used only when you select Private Cloud Compute in Playground, supported labs, or Apple Watch."
                    )
                )
                serviceRow(
                    title: String(localized: "Google Gemini API"),
                    detail: String(
                        localized: """
                        In the Gemini Video lab, your selected video and prompt are sent directly to \
                        generativelanguage.googleapis.com using your own Google AI Studio API key.
                        """
                    )
                )
                serviceRow(
                    title: String(localized: "Search1API (Web Search)"),
                    detail: String(
                        localized: "When you enable and invoke the Web Search tool, search queries are sent to api.search1api.com."
                    )
                )
                serviceRow(
                    title: String(localized: "Open-Meteo (Weather)"),
                    detail: String(
                        localized: "When you enable and invoke the Weather tool, city coordinates are sent to api.open-meteo.com."
                    )
                )
                serviceRow(
                    title: String(localized: "Web Metadata, Apple Services & Speech"),
                    detail: String(
                        localized: """
                        Web Metadata fetches page previews from requested URLs. Music and Location tools query Apple Music \
                        catalog and Apple Maps. Voice input may use Apple speech recognition servers.
                        """
                    )
                )
                serviceRow(
                    title: String(localized: "Hugging Face (Document Q&A)"),
                    detail: String(
                        localized: "On first use of Document Q&A, the app downloads a local embedding model from huggingface.co."
                    )
                )
            }

            Section("Permissions") {
                Text(
                    """
                    System permissions (Microphone, Speech Recognition, Contacts, Calendar, Reminders, Location, HealthKit, \
                    and Apple Music) are requested only when you run a feature that needs them and can be revoked in Settings.
                    """
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }

            if let supportURL {
                Section("Privacy Questions") {
                    Link(destination: supportURL) {
                        Label("Contact Support", systemImage: "exclamationmark.bubble")
                    }
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Privacy & Data")
#if !os(macOS)
        .navigationBarTitleDisplayMode(.inline)
#endif
    }

    private func serviceRow(title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            Text(title)
                .font(.subheadline.weight(.semibold))
            Text(detail)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}

#Preview {
    NavigationStack {
        PrivacyOverviewView()
    }
}
