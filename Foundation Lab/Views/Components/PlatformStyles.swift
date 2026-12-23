//
//  PlatformStyles.swift
//  Foundation Lab
//

import SwiftUI

extension View {
    /// The Liquid Glass button styles are unavailable in visionOS, whose own styles already use glass.
    func glassButtonStyle() -> some View {
#if os(visionOS)
        buttonStyle(.bordered)
#else
        buttonStyle(.glass)
#endif
    }

    func prominentGlassButtonStyle() -> some View {
#if os(visionOS)
        buttonStyle(.borderedProminent)
#else
        buttonStyle(.glassProminent)
#endif
    }
}
