//
//  ErrorRecoveryLabLiveView.swift
//  FoundationLab
//

import SwiftUI

@available(iOS 27.0, macOS 27.0, visionOS 27.0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
struct ErrorRecoveryLabLiveView: View {
    @State private var model = ErrorRecoveryLabModel()

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Spacing.xLarge) {
                scenarioSection

                if let message = model.message {
                    Label {
                        Text(message)
                    } icon: {
                        Image(systemName: model.didFail ? "exclamationmark.triangle.fill" : "info.circle.fill")
                            .foregroundStyle(model.didFail ? Color.orange : Color.secondary)
                    }
                    .font(.callout)
                    .padding(Spacing.medium)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.quaternary, in: .rect(cornerRadius: CornerRadius.medium))
                    .accessibilityElement(children: .combine)
                }

                if let result = model.result {
                    resultSection(result)
                }

                CodeDisclosure(code: model.scenario.code)
                    .id(model.scenario)
            }
            .frame(maxWidth: FoundationLabLayout.readableContentWidth, alignment: .leading)
            .padding(.horizontal, Spacing.medium)
            .padding(.vertical, Spacing.large)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("Error Recovery")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.large)
        #endif
        .onDisappear(perform: model.cancel)
    }

    private var scenarioSection: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            MenuPicker("Scenario", selection: $model.scenario, value: model.scenario.title, showsTitle: true) {
                ForEach(ErrorRecoveryScenario.allCases) { scenario in
                    Text(scenario.title).tag(scenario)
                }
            }
            .frame(minHeight: FoundationLabLayout.minimumTouchTarget)
            .disabled(model.isRunning)

            Text(model.scenario.explanation)
                .font(.callout)
                .foregroundStyle(.secondary)

            if let unavailableMessage = model.unavailableMessage {
                Label(unavailableMessage, systemImage: "exclamationmark.circle.fill")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                Button(
                    model.isRunning ? "Stop" : "Run",
                    systemImage: model.isRunning ? "stop.fill" : "play.fill"
                ) {
                    if model.isRunning {
                        model.cancel()
                    } else {
                        model.run()
                    }
                }
                .prominentGlassButtonStyle()
                .controlSize(.large)
                .frame(maxWidth: .infinity, minHeight: FoundationLabLayout.minimumTouchTarget)
            }
        }
    }

    private func resultSection(_ result: ErrorRecoveryResult) -> some View {
        Xcode27Section(String(localized: "Observed Results")) {
            Xcode27KeyValueList(items: [
                (String(localized: "Error"), result.errorName),
                (String(localized: "Details"), result.details),
                (String(localized: "Recovery"), result.recovery),
                (String(localized: "Response"), result.response)
            ])
        }
    }
}
