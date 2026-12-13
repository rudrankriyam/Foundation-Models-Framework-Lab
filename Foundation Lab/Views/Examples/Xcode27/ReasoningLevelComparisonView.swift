//
//  ReasoningLevelComparisonView.swift
//  FoundationLab
//

import SwiftUI

struct ReasoningLevelComparisonView: View {
    var body: some View {
        if #available(iOS 27.0, macOS 27.0, visionOS 27.0, *) {
            ReasoningLevelComparisonLiveView()
        } else {
            unsupportedView
        }
    }

    private var unsupportedView: some View {
        ContentUnavailableView(
            "OS 27 Required",
            systemImage: "brain.head.profile.slash",
            description: Text("Live reasoning levels require iOS 27, macOS 27, or visionOS 27.")
        )
        .navigationTitle("Reasoning Levels")
    }
}

#Preview {
    NavigationStack {
        ReasoningLevelComparisonView()
    }
}
