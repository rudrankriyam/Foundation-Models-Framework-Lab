//
//  ErrorRecoveryScenario.swift
//  FoundationLab
//

import Foundation

enum ErrorRecoveryScenario: String, CaseIterable, Identifiable, Sendable {
    case contextOverflow
    case guardrail
    case concurrentRequests
    case unsupportedGuide

    var id: String { rawValue }

    var title: String {
        switch self {
        case .contextOverflow:
            String(localized: "Too Much Text")
        case .guardrail:
            String(localized: "Blocked Request")
        case .concurrentRequests:
            String(localized: "Session Busy")
        case .unsupportedGuide:
            String(localized: "Unsupported Guide")
        }
    }

    var explanation: String {
        switch self {
        case .contextOverflow:
            String(
                localized: "Sends more text than the context window holds. The error reports both sizes, so the app can shorten the text."
            )
        case .guardrail:
            String(localized: "Sends a request that the safety guardrails block. Sending it again will not help, so the app moves on.")
        case .concurrentRequests:
            String(localized: "Sends a second request while the session is answering the first. The app waits, then tries again.")
        case .unsupportedGuide:
            String(localized: "Uses a pattern guide that the model cannot follow. The app falls back to a simpler pattern.")
        }
    }

    var code: String {
        switch self {
        case .contextOverflow:
            """
            func summarize(_ text: String, in session: LanguageModelSession) async throws -> String {
                do {
                    return try await session.respond(to: text).content
                } catch LanguageModelError.contextSizeExceeded(let details) {
                    // Leave room for the instructions and the response.
                    let length = text.count * details.contextSize / max(details.tokenCount, 1) * 7 / 10
                    return try await session.respond(to: String(text.prefix(length))).content
                }
            }
            """
        case .guardrail:
            """
            do {
                let response = try await session.respond(to: prompt)
                print(response.content)
            } catch LanguageModelError.guardrailViolation {
                // The same prompt will be blocked again. Ask for a different one.
                print("I can't help with that. Try asking something else.")
            } catch LanguageModelError.refusal(let refusal) {
                // The model declined. It can explain why.
                print(try await refusal.explanation.content)
            }
            """
        case .concurrentRequests:
            """
            func ask(_ prompt: String, in session: LanguageModelSession) async throws -> String {
                for _ in 1...5 {
                    do {
                        return try await session.respond(to: prompt).content
                    } catch LanguageModelSession.Error.concurrentRequests {
                        // A session answers one request at a time. Wait, then send this one again.
                        repeat {
                            try await Task.sleep(for: .milliseconds(100))
                        } while session.isResponding
                    }
                }
                // Still busy after five tries: the caller gets the error.
                return try await session.respond(to: prompt).content
            }

            // Either request can be the one that fails.
            async let river = ask("Describe a river.", in: session)
            async let lake = ask("Describe a lake.", in: session)
            print(try await river)
            print(try await lake)
            """
        case .unsupportedGuide:
            """
            func schema(matching pattern: Regex<Substring>) throws -> GenerationSchema {
                let code = DynamicGenerationSchema.Property(
                    name: "code",
                    schema: DynamicGenerationSchema(type: String.self, guides: [.pattern(pattern)])
                )
                return try GenerationSchema(
                    root: DynamicGenerationSchema(name: "Product", properties: [code]),
                    dependencies: []
                )
            }

            // The on-device model does not support [A-Z], ^ or $ in a pattern.
            let preferred = try Regex("[A-Z]{3}-[0-9]{3}", as: Substring.self)

            do {
                let response = try await session.respond(to: prompt, schema: schema(matching: preferred))
                print(response.content.jsonString)
            } catch LanguageModelError.unsupportedGenerationGuide {
                let response = try await session.respond(to: prompt, schema: schema(matching: /\\w{3}-\\d{3}/))
                print(response.content.jsonString)
            }
            """
        }
    }
}
