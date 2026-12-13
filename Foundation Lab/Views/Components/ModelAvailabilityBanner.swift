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
                VStack(alignment: .leading, spacing: Spacing.small) {
                    Label {
                        VStack(alignment: .leading, spacing: Spacing.xSmall) {
                            Text("Apple Intelligence Unavailable")
                                .font(.subheadline.weight(.semibold))

                            Text(message)
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        }
                    } icon: {
                        Image(systemName: "sparkles.slash")
                            .foregroundStyle(.orange)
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
                .accessibilityElement(children: .combine)
            }
        }
        .onAppear(perform: refreshAvailability)
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                refreshAvailability()
            }
        }
    }

    private func refreshAvailability() {
        availability = SystemLanguageModel.default.availability
    }
}
