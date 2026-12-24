//
//  LibraryRowIcon.swift
//  Foundation Lab
//

import SwiftUI

/// The icon of a Library row. On the solid color of a selected row it follows the text instead of the tint.
struct LibraryRowIcon: View {
    let systemImage: String
    @Environment(\.backgroundProminence) private var backgroundProminence

    var body: some View {
        Image(systemName: systemImage)
            .font(.title3)
            .foregroundStyle(backgroundProminence == .increased ? AnyShapeStyle(.primary) : AnyShapeStyle(.tint))
            .symbolRenderingMode(.hierarchical)
            .accessibilityHidden(true)
    }
}
