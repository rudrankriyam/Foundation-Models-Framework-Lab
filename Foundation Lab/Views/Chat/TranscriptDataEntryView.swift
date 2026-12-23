//
//  TranscriptDataEntryView.swift
//  FoundationLab
//

import FoundationModels
import SwiftUI
import UniformTypeIdentifiers

/// Names the type and size of a data entry, because its bytes have no general presentation.
@available(iOS 27.2, macOS 27.2, visionOS 27.2, *)
struct TranscriptDataEntryView: View {
    let entry: Transcript.DataEntry

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                Text("Data Entry")
                Text(verbatim: entry.contentType.summary(of: entry.content))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: "doc")
                .foregroundStyle(.tint)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Spacing.large)
        .accessibilityElement(children: .combine)
    }
}

extension UTType {
    func summary(of data: Data) -> String {
        "\(localizedDescription ?? identifier), \(data.count.formatted(.byteCount(style: .file)))"
    }
}
