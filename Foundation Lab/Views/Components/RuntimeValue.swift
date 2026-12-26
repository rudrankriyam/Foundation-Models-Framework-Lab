//
//  RuntimeValue.swift
//  Foundation Lab
//

import FoundationModelsKit
import SwiftUI

/// A runtime as the value of a list row. A `Label` there makes the row several times too tall.
struct RuntimeValue: View {
    let runtime: FoundationModelRuntime

    var body: some View {
        HStack(spacing: Spacing.small) {
            Image(systemName: runtime.systemImage)
                .accessibilityHidden(true)
            Text(LocalizedStringKey(runtime.displayName))
        }
    }
}
