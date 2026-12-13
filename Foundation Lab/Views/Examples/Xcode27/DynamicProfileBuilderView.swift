//
//  DynamicProfileBuilderView.swift
//  FoundationLab
//
import SwiftUI

struct DynamicProfileBuilderView: View {
    var body: some View {
        if #available(iOS 27.0, macOS 27.0, visionOS 27.0, *) {
            DynamicProfileBuilderLiveView()
        } else {
            unsupportedView
        }
    }

    private var unsupportedView: some View {
        ContentUnavailableView(
            "OS 27 Required",
            systemImage: "slider.horizontal.below.rectangle",
            description: Text("Live dynamic profiles require iOS 27, macOS 27, or visionOS 27.")
        )
        .navigationTitle("Session Profile Builder")
    }
}

#Preview {
    NavigationStack {
        DynamicProfileBuilderView()
    }
}
