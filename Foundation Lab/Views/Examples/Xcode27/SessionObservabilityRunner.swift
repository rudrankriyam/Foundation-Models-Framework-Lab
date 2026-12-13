//
//  SessionObservabilityRunner.swift
//  FoundationLab
//

import Foundation

import FoundationModels

enum SessionObservabilityRunner {
    enum RunError: LocalizedError {
        case modelUnavailable(String)
        case toolCallingUnavailable
        case emptyTranscript

        var errorDescription: String? {
            switch self {
            case .modelUnavailable(let message):
                message
            case .toolCallingUnavailable:
                String(localized: "This system language model does not support tool calling, which this lab requires.")
            case .emptyTranscript:
                String(localized: "The session completed without observable transcript entries.")
            }
        }
    }

    @available(iOS 27.0, macOS 27.0, visionOS 27.0, *)
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    static func run(
        prompt: String,
        labIdentifier: String,
        requestsReasoning: Bool = false
    ) async throws -> SessionTranscriptSnapshot {
        let model = SystemLanguageModel.default
        if let message = ModelAvailabilitySupport.onDeviceUnavailabilityMessage(for: model.availability) {
            throw RunError.modelUnavailable(message)
        }
        guard model.capabilities.contains(.toolCalling) else {
            throw RunError.toolCallingUnavailable
        }

        let reasoningLevel: ContextOptions.ReasoningLevel? = if requestsReasoning,
                                                               model.capabilities.contains(.reasoning) {
            .moderate
        } else {
            nil
        }

        let session = LanguageModelSession(
            profile: SessionObservabilityProfile(reasoningLevel: reasoningLevel)
        )
        _ = try await session.respond(
            to: prompt,
            metadata: ["foundationLab.example": labIdentifier]
        )
        try Task.checkCancellation()

        let snapshot = SessionTranscriptSnapshot(transcript: session.transcript)
        guard !snapshot.entries.isEmpty else {
            throw RunError.emptyTranscript
        }
        return snapshot
    }
}
