//
//  PendingExperimentAlert.swift
//  Foundation Lab
//

import SwiftUI

struct PendingExperimentAlert: ViewModifier {
    let experimentStore: ExperimentStore

    func body(content: Content) -> some View {
        content.alert(
            "Discard your changes?",
            isPresented: isPresented,
            presenting: experimentStore.pendingExperiment
        ) { configuration in
            Button("Discard Changes and Open", role: .destructive) {
                experimentStore.confirmPendingExperiment(configuration)
            }
            Button("Keep Editing", role: .cancel, action: experimentStore.cancelPendingExperiment)
        } message: { _ in
            Text("Unsaved changes to this experiment will be lost.")
        }
    }

    private var isPresented: Binding<Bool> {
        Binding(
            get: { experimentStore.pendingExperiment != nil },
            set: { isPresented in
                if !isPresented {
                    experimentStore.cancelPendingExperiment()
                }
            }
        )
    }
}
