//
//  FoundationModelsError.swift
//  FoundationLab
//
//  Created by Rudrank Riyam on 6/9/25.
//

import Foundation
import FoundationLabCore
import FoundationModelsKit
import FoundationModels

/// Custom error types for Foundation Models operations
nonisolated enum FoundationModelsError: LocalizedError, Sendable {
    case sessionCreationFailed
    case responseGenerationFailed(String)
    case toolCallFailed(String)
    case streamingFailed(String)
    case modelUnavailable(String)

    var errorDescription: String? {
        switch self {
        case .sessionCreationFailed:
            return String(localized: "The model session couldn’t start. Check model availability and try again.")
        case .responseGenerationFailed(let message):
            return String(localized: "The model couldn’t generate a response. \(message)")
        case .toolCallFailed(let message):
            return String(localized: "The tool couldn’t finish. \(message)")
        case .streamingFailed(let message):
            return String(localized: "The response stream ended unexpectedly. \(message)")
        case .modelUnavailable(let message):
            return String(localized: "The model isn’t available. \(message)")
        }
    }
}

/// Helper for handling LanguageModelSession errors
struct FoundationModelsErrorHandler: Sendable {
    static func handleGenerationError(_ error: LanguageModelSession.GenerationError) -> String {
        switch error {
        case .exceededContextWindowSize(let context):
            return detailedMessage(
                String(localized: "This session ran out of context. Shorten the prompt or start a new experiment."),
                details: context.debugDescription
            )
        case .assetsUnavailable(let context):
            return detailedMessage(
                String(localized: "The model isn’t ready. Wait for Apple Intelligence to finish downloading, then try again."),
                details: context.debugDescription
            )
        case .guardrailViolation(let context):
            return detailedMessage(
                String(localized: "The request or response triggered a safety guardrail. Revise the prompt and try again."),
                details: context.debugDescription
            )
        case .decodingFailure(let context):
            return detailedMessage(
                String(localized: "The response didn’t match the requested schema. Review the schema and generation guides."),
                details: context.debugDescription
            )
        case .unsupportedGuide(let context):
            return detailedMessage(
                String(localized: "The model doesn’t support one of these generation guides. Simplify or remove the guide."),
                details: context.debugDescription
            )
        case .unsupportedLanguageOrLocale(let context):
            return detailedMessage(
                String(localized: "The model doesn’t support this language or locale. Choose a supported language and try again."),
                details: context.debugDescription
            )
        case .rateLimited(let context):
            return detailedMessage(
                String(localized: "The model is receiving too many requests. Wait a moment, then try again."),
                details: context.debugDescription
            )
        case .concurrentRequests(let context):
            return detailedMessage(
                String(localized: "Another request is already running in this session. Wait for it to finish or stop it first."),
                details: context.debugDescription
            )
        case .refusal(_, let context):
            return detailedMessage(
                String(localized: "The model declined this request. Revise the prompt or try a different task."),
                details: context.debugDescription
            )
        @unknown default:
            return String(localized: "The model couldn’t generate a response. Try again or start a new experiment.")
        }
    }

    static func handleToolCallError(_ error: LanguageModelSession.ToolCallError) -> String {
        return String(
            localized: "The \(error.tool.name) tool couldn’t finish. \(error.underlyingError.localizedDescription)"
        )
    }

    @available(iOS 27.0, macOS 27.0, visionOS 27.0, watchOS 27.0, *)
    static func handlePrivateCloudComputeError(_ error: PrivateCloudComputeLanguageModel.Error) -> String {
        switch error {
        case .networkFailure(let context):
            return detailedMessage(
                String(localized: "Private Cloud Compute couldn’t connect. Check the network and try again."),
                details: context.debugDescription
            )
        case .quotaLimitReached(let context):
            return detailedMessage(
                String(localized: "Private Cloud Compute has reached its request limit. Wait before trying again."),
                details: context.debugDescription
            )
        case .serviceUnavailable(let context):
            return detailedMessage(
                String(localized: "Private Cloud Compute is temporarily unavailable. Try again later."),
                details: context.debugDescription
            )
        @unknown default:
            return String(localized: "Private Cloud Compute couldn’t complete the request. Try again later.")
        }
    }

    @available(iOS 27.0, macOS 27.0, visionOS 27.0, watchOS 27.0, *)
    static func handleLanguageModelError(_ error: LanguageModelError) -> String {
        switch error {
        case .contextSizeExceeded(let context):
            return detailedMessage(
                String(localized: "This session ran out of context. Shorten the prompt or start a new experiment."),
                details: context.debugDescription
            )
        case .rateLimited(let context):
            return detailedMessage(
                String(localized: "The model is receiving too many requests. Wait a moment, then try again."),
                details: context.debugDescription
            )
        case .guardrailViolation(let context):
            return detailedMessage(
                String(localized: "The request or response triggered a safety guardrail. Revise the prompt and try again."),
                details: context.debugDescription
            )
        case .refusal(let context):
            return detailedMessage(
                String(localized: "The model declined this request. Revise the prompt or try a different task."),
                details: context.debugDescription
            )
        case .unsupportedCapability(let context):
            return detailedMessage(
                String(localized: "The model doesn’t support something this request needs. Change the request or choose another model."),
                details: context.debugDescription
            )
        case .unsupportedTranscriptContent(let context):
            return detailedMessage(
                String(localized: "The model can’t read part of this conversation. Start a new experiment and try again."),
                details: context.debugDescription
            )
        case .unsupportedGenerationGuide(let context):
            return detailedMessage(
                String(localized: "The model doesn’t support one of these generation guides. Simplify or remove the guide."),
                details: context.debugDescription
            )
        case .unsupportedLanguageOrLocale(let context):
            return detailedMessage(
                String(localized: "The model doesn’t support this language or locale. Choose a supported language and try again."),
                details: context.debugDescription
            )
        case .timeout(let context):
            return detailedMessage(
                String(localized: "The model took too long to respond. Try again or shorten the prompt."),
                details: context.debugDescription
            )
        @unknown default:
            return String(localized: "The model couldn’t generate a response. Try again or start a new experiment.")
        }
    }

    @available(iOS 27.0, macOS 27.0, visionOS 27.0, watchOS 27.0, *)
    static func handleSessionError(_ error: LanguageModelSession.Error) -> String {
        switch error {
        case .concurrentRequests:
            return String(localized: "Another request is already running in this session. Wait for it to finish or stop it first.")
        case .transcriptMutationWhileResponding:
            return String(localized: "The conversation changed while the model was responding. Wait for it to finish, then try again.")
        @unknown default:
            return String(localized: "The model couldn’t generate a response. Try again or start a new experiment.")
        }
    }

    @available(iOS 27.0, macOS 27.0, visionOS 27.0, *)
    static func handleSystemModelError(_ error: SystemLanguageModel.Error) -> String {
        switch error {
        case .assetsUnavailable(let context):
            return detailedMessage(
                String(localized: "The model isn’t ready. Wait for Apple Intelligence to finish downloading, then try again."),
                details: context.debugDescription
            )
        @unknown default:
            return String(localized: "The on-device model is currently unavailable.")
        }
    }

    @available(iOS 27.0, macOS 27.0, visionOS 27.0, watchOS 27.0, *)
    static func handleOS27Error(_ error: Error) -> String? {
        switch error {
        case let error as LanguageModelError:
            handleLanguageModelError(error)
        case let error as LanguageModelSession.Error:
            handleSessionError(error)
        case let error as SystemLanguageModel.Error:
            handleSystemModelError(error)
        case let error as PrivateCloudComputeLanguageModel.Error:
            handlePrivateCloudComputeError(error)
        case let error as GeneratedContent.ParsingError:
            detailedMessage(
                String(localized: "The response didn’t match the requested schema. Review the schema and generation guides."),
                details: error.debugDescription
            )
        default:
            nil
        }
    }

    /// Consolidates error handling for LanguageModelSession operations
    static func handleError(_ error: Error) -> String {
        if let generationError = error as? LanguageModelSession.GenerationError {
            return handleGenerationError(generationError)
        }

        if let toolCallError = error as? LanguageModelSession.ToolCallError {
            return handleToolCallError(toolCallError)
        }

        if #available(iOS 27.0, macOS 27.0, visionOS 27.0, watchOS 27.0, *),
           let message = handleOS27Error(error) {
            return message
        }

        if error is FoundationLabCoreError || error is FoundationModelsError {
            return error.localizedDescription
        }

        if let missingModelError = missingModelError(in: error) {
            return detailedMessage(
                String(localized: "The on-device model couldn’t run here. Try again on a device with Apple Intelligence turned on."),
                details: "\(missingModelError.domain) \(missingModelError.code)"
            )
        }

        return String(localized: "Something went wrong. \(error.localizedDescription)")
    }

    private static func detailedMessage(_ message: String, details: String) -> String {
        "\(message) \(String(localized: "Details:")) \(details)"
    }
}

private extension FoundationModelsErrorHandler {
    /// Private error types of the system for a model that is reported as available but is not there, such as in a simulator.
    static let missingModelDomains: Set<String> = [
        "ModelManagerServices.ModelManagerError",
        "ModelCatalog.CatalogErrors.AssetErrors"
    ]

    /// The framework wraps these errors in an `NSError` that cannot be cast to `LanguageModelError`, despite its domain.
    static func missingModelError(in error: Error) -> NSError? {
        let error = error as NSError
        if missingModelDomains.contains(error.domain) { return error }
        return error.underlyingErrors.lazy.compactMap { missingModelError(in: $0) }.first
    }
}
