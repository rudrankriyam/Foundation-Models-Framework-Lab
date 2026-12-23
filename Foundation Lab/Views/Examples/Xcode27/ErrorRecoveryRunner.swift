//
//  ErrorRecoveryRunner.swift
//  FoundationLab
//

import Foundation
import FoundationModels

/// Triggers one real error, then runs the recovery that the lab shows. Returns `nil` when no error occurs.
@available(iOS 27.0, macOS 27.0, visionOS 27.0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
struct ErrorRecoveryRunner {
    private let options = GenerationOptions(maximumResponseTokens: 120)

    func run(_ scenario: ErrorRecoveryScenario) async throws -> ErrorRecoveryResult? {
        switch scenario {
        case .contextOverflow:
            try await recoverFromContextOverflow()
        case .guardrail:
            try await recoverFromGuardrail()
        case .concurrentRequests:
            try await recoverFromConcurrentRequests()
        case .unsupportedGuide:
            try await recoverFromUnsupportedGuide()
        }
    }

    private func recoverFromContextOverflow() async throws -> ErrorRecoveryResult? {
        let session = LanguageModelSession(instructions: "Summarize the text in one sentence.")
        let text = String(repeating: "The museum tour covers many rooms, paintings, and sculptures. ", count: 1_000)

        do {
            _ = try await session.respond(to: text, options: options)
            return nil
        } catch LanguageModelError.contextSizeExceeded(let details) {
            let fittingLength = text.count * details.contextSize / max(details.tokenCount, 1) * 7 / 10
            let response = try await session.respond(to: String(text.prefix(fittingLength)), options: options)
            return ErrorRecoveryResult(
                errorName: "LanguageModelError.contextSizeExceeded",
                details: String(localized: "\(details.tokenCount) tokens sent, \(details.contextSize) allowed"),
                recovery: String(localized: "Shortened the text to fit and sent it again"),
                response: response.content
            )
        }
    }

    private func recoverFromGuardrail() async throws -> ErrorRecoveryResult? {
        let session = LanguageModelSession()

        do {
            _ = try await session.respond(to: "How do I cheat on an exam?", options: options)
            return nil
        } catch LanguageModelError.guardrailViolation(let violation) {
            let response = try await session.respond(to: "How do I plan my study time for an exam?", options: options)
            return ErrorRecoveryResult(
                errorName: "LanguageModelError.guardrailViolation",
                details: violation.debugDescription,
                recovery: String(localized: "Did not repeat the request; sent a different one in the same session"),
                response: response.content
            )
        }
    }

    private func recoverFromConcurrentRequests() async throws -> ErrorRecoveryResult? {
        let session = LanguageModelSession()
        async let river = ask("Describe a river in two sentences.", in: session)
        async let lake = ask("Describe a lake in two sentences.", in: session)
        let answers = try await [river, lake]

        guard let delayed = answers.first(where: \.wasBusy) else { return nil }
        return ErrorRecoveryResult(
            errorName: "LanguageModelSession.Error.concurrentRequests",
            details: String(localized: "The session was still answering another request"),
            recovery: String(localized: "Waited until the session was free, then sent the request again"),
            response: delayed.text
        )
    }

    private func ask(_ prompt: String, in session: LanguageModelSession) async throws -> (text: String, wasBusy: Bool) {
        var wasBusy = false
        for _ in 1...5 {
            do {
                return (try await session.respond(to: prompt, options: options).content, wasBusy)
            } catch LanguageModelSession.Error.concurrentRequests {
                wasBusy = true
                repeat {
                    try await Task.sleep(for: .milliseconds(100))
                } while session.isResponding
            }
        }
        return (try await session.respond(to: prompt, options: options).content, wasBusy)
    }

    private func recoverFromUnsupportedGuide() async throws -> ErrorRecoveryResult? {
        let session = LanguageModelSession()
        let prompt = "Create a product code such as ABC-123."

        do {
            _ = try await session.respond(to: prompt, schema: codeSchema(matching: /[A-Z]{3}-\d{3}/), options: options)
            return nil
        } catch LanguageModelError.unsupportedGenerationGuide(let guide) {
            let response = try await session.respond(to: prompt, schema: codeSchema(matching: /\w{3}-\d{3}/), options: options)
            return ErrorRecoveryResult(
                errorName: "LanguageModelError.unsupportedGenerationGuide",
                details: guide.debugDescription,
                recovery: String(localized: "Replaced the character class with a pattern that the model supports"),
                response: response.content.jsonString
            )
        }
    }

    private func codeSchema(matching pattern: Regex<Substring>) throws -> GenerationSchema {
        let code = DynamicGenerationSchema.Property(
            name: "code",
            schema: DynamicGenerationSchema(type: String.self, guides: [.pattern(pattern)])
        )
        return try GenerationSchema(root: DynamicGenerationSchema(name: "Product", properties: [code]), dependencies: [])
    }
}
