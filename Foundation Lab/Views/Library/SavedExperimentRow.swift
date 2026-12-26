//
//  SavedExperimentRow.swift
//  Foundation Lab
//

import FoundationLabCore
import FoundationModelsKit
import SwiftUI

struct SavedExperimentRow: View {
    let experiment: FoundationLabExperimentConfiguration
    @Environment(\.backgroundProminence) private var backgroundProminence

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                Text(experiment.name)
                    .font(.headline)

                Group {
                    if experiment.summary.isEmpty {
                        Text(LocalizedStringKey(experiment.kind.displayName))
                    } else {
                        Text(experiment.summary)
                    }
                }
                .font(.subheadline)
                .foregroundStyle(backgroundProminence == .increased ? .primary : .secondary)
                .fixedSize(horizontal: false, vertical: true)

                Label(
                    experiment.modifiedAt.formatted(date: .abbreviated, time: .omitted),
                    systemImage: "clock"
                )
                .font(.subheadline)
                .foregroundStyle(backgroundProminence == .increased ? .primary : .secondary)
            }
        } icon: {
            LibraryRowIcon(systemImage: experiment.kind.systemImage)
        }
        .padding(.vertical, Spacing.xSmall)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    List {
        SavedExperimentRow(
            experiment: FoundationLabExperimentConfiguration(
                name: "Trip Planning Agent",
                summary: "Uses weather and calendar context",
                kind: .toolUse,
                selectedTools: [.weather, .calendar]
            )
        )
    }
}
