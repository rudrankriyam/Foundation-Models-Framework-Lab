//
//  ModelAvailabilitySupport.swift
//  FoundationLab
//

import Foundation
import FoundationModels
#if canImport(AppKit)
import AppKit
#endif
#if canImport(UIKit)
import UIKit
#endif

/// Shared helpers for formatting Apple Intelligence availability and opening Settings.
enum ModelAvailabilitySupport {
    static func onDeviceUnavailabilityMessage(
        for availability: SystemLanguageModel.Availability = SystemLanguageModel.default.availability
    ) -> String? {
        switch availability {
        case .available:
            return nil
        case .unavailable(.deviceNotEligible):
            return String(
                localized: "This device doesn’t support Apple Intelligence, which Foundation Lab needs to run the on-device model."
            )
        case .unavailable(.appleIntelligenceNotEnabled):
            return String(
                localized: "Apple Intelligence is turned off. Turn it on in Settings, then return to Foundation Lab and try again."
            )
        case .unavailable(.modelNotReady):
            return String(
                localized: "The on-device Apple Intelligence model is still preparing or downloading. Try again when it finishes."
            )
        @unknown default:
            return String(localized: "Apple Intelligence isn’t available right now. Check Settings or try again later.")
        }
    }

    static var isAppleIntelligenceDisabled: Bool {
        SystemLanguageModel.default.availability == .unavailable(.appleIntelligenceNotEnabled)
    }

    @MainActor
    static func openAppleIntelligenceSettings() {
#if os(iOS) || os(visionOS)
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
#elseif os(macOS)
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.siri") {
            NSWorkspace.shared.open(url)
        }
#endif
    }

    static func performOnDevice<T>(
        _ operation: () async throws -> T
    ) async throws -> T {
        if let message = onDeviceUnavailabilityMessage() {
            throw FoundationModelsError.modelUnavailable(message)
        }

        do {
            return try await operation()
        } catch let error as FoundationModelsError {
            throw error
        } catch {
            throw FoundationModelsError.responseGenerationFailed(
                FoundationModelsErrorHandler.handleError(error)
            )
        }
    }
}
