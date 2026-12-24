//
//  LibraryTemplateRow.swift
//  Foundation Lab
//

import FoundationLabCore
import FoundationModelsKit
import SwiftUI

struct LibraryTemplateRow: View {
    let template: ExperimentTemplate
    @Environment(\.backgroundProminence) private var backgroundProminence

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                Text(template.title)
                    .font(.headline)

                Text(template.summary)
                    .font(.subheadline)
                    .foregroundStyle(backgroundProminence == .increased ? .primary : .secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        } icon: {
            LibraryRowIcon(systemImage: template.systemImage)
        }
        .padding(.vertical, Spacing.xSmall)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(template.title)
        .accessibilityValue(
            "\(template.summary) \(template.launch.displayName)"
        )
    }
}

#Preview {
    List {
        LibraryTemplateRow(template: ExperimentTemplate.curatedLibrary[1])
    }
}
