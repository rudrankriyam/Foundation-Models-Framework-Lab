//
//  ModelAvailabilityBanner.swift
//  FoundationLab
//

import FoundationModels
import SwiftUI

/// Inline notice shown when Apple Intelligence is unavailable for on-device model runs.
struct ModelAvailabilityBanner: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var availability = SystemLanguageModel.default.availability

    var body: some View {
        Group {
            if let message = ModelAvailabilitySupport.onDeviceUnavailabilityMessage(for: availability) {
                bannerContent(message: message)
            }
        }
        .onAppear(perform: refreshAvailability)
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                refreshAvailability()
            }
        }
    }

    private func bannerContent(message: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: Spacing.xSmall) {
                    Text("Apple Intelligence Unavailable")
                        .font(.subheadline.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)

                    Text(message)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if availability == .unavailable(.appleIntelligenceNotEnabled) {
                Button("Open Settings") {
                    ModelAvailabilitySupport.openAppleIntelligenceSettings()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(Spacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary, in: .rect(cornerRadius: CornerRadius.medium))
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }

    private func refreshAvailability() {
        availability = SystemLanguageModel.default.availability
    }
}
