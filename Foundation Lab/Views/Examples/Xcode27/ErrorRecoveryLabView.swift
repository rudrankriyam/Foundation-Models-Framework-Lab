//
//  ErrorRecoveryLabView.swift
//  FoundationLab
//

import SwiftUI

struct ErrorRecoveryLabView: View {
    var body: some View {
        if #available(iOS 27.0, macOS 27.0, visionOS 27.0, *) {
            ErrorRecoveryLabLiveView()
        } else {
            ContentUnavailableView(
                "OS 27 Required",
                systemImage: "arrow.uturn.backward.circle",
                description: Text("The error types in this lab are thrown on OS 27 and later.")
            )
            .navigationTitle("Error Recovery")
        }
    }
}

#Preview {
    NavigationStack {
        ErrorRecoveryLabView()
    }
}
