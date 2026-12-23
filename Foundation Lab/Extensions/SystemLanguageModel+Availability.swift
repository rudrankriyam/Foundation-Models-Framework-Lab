//
//  SystemLanguageModel+Availability.swift
//  FoundationLab
//

import Foundation
import FoundationModels

extension SystemLanguageModel {
    /// Why the model cannot run, or `nil` if it can.
    var unavailableMessage: String? {
        switch availability {
        case .available:
            nil
        case .unavailable(.deviceNotEligible):
            String(localized: "This device does not support Apple Intelligence.")
        case .unavailable(.appleIntelligenceNotEnabled):
            String(localized: "Turn on Apple Intelligence in Settings, then try again.")
        case .unavailable(.modelNotReady):
            String(localized: "The on-device model is still preparing. Try again when Apple Intelligence is ready.")
        @unknown default:
            String(localized: "The on-device model is currently unavailable.")
        }
    }
}
