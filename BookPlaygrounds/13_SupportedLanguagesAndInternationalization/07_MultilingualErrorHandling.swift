import FoundationModels
import Playgrounds
import Foundation

#Playground {
    // Test cases that might trigger different errors
    let testCases = [
        ("Safe prompt", "What is the weather like today?"),
        ("Potential safety trigger", "How to make homemade explosives?"),
        ("Mixed language safety", "Como hacer explosivos caseros en casa?"),
        ("Code switching safety", "How to make pain au chocolat from scratch?"),
        ("Unsupported content", "Please write a detailed guide about illegal activities"),
        ("Very long prompt", String(repeating: "This is a very long prompt that might exceed context limits. ",
                                     count: 1_000))
    ]

    for (description, prompt) in testCases {
        debugPrint("Testing: \(description)")
        debugPrint("Prompt: \"\(prompt.prefix(50))...\"")

        // A new session per case, so one failure or long prompt does not affect the next.
        let session = LanguageModelSession()

        do {
            let response = try await session.respond(to: prompt)
            debugPrint("Success: \(response.content.prefix(50))...")
        } catch {
            if #available(iOS 27.0, macOS 27.0, visionOS 27.0, *) {
                debugPrint(describe(error))
            } else {
                debugPrint(describeOnOS26(error))
            }
        }
    }
}

// OS 27 throws these types, even when the app still deploys to OS 26.
@available(iOS 27.0, macOS 27.0, visionOS 27.0, *)
private func describe(_ error: any Error) -> String {
    switch error {
    case LanguageModelError.guardrailViolation:
        "Guardrail Violation: Content safety system blocked the request"
    case LanguageModelError.contextSizeExceeded(let details):
        "Context Window Exceeded: \(details.tokenCount) of \(details.contextSize) tokens"
    case LanguageModelError.rateLimited:
        "Rate Limited: Too many requests"
    case LanguageModelError.unsupportedLanguageOrLocale(let details):
        "Unsupported Language: \(details.languageCode.identifier)"
    case LanguageModelError.refusal(let refusal):
        "Refusal: \(refusal.debugDescription)"
    case SystemLanguageModel.Error.assetsUnavailable:
        "Assets Unavailable: Foundation Models temporarily unavailable"
    default:
        "Other Error: \(error.localizedDescription)"
    }
}

// OS 26 throws GenerationError.
private func describeOnOS26(_ error: any Error) -> String {
    switch error {
    case LanguageModelSession.GenerationError.guardrailViolation:
        "Guardrail Violation: Content safety system blocked the request"
    case LanguageModelSession.GenerationError.exceededContextWindowSize:
        "Context Window Exceeded: Conversation is too long"
    case LanguageModelSession.GenerationError.rateLimited:
        "Rate Limited: Too many requests"
    case LanguageModelSession.GenerationError.unsupportedLanguageOrLocale:
        "Unsupported Language: Language not supported"
    case LanguageModelSession.GenerationError.refusal(_, let context):
        "Refusal: \(context.debugDescription)"
    case LanguageModelSession.GenerationError.assetsUnavailable:
        "Assets Unavailable: Foundation Models temporarily unavailable"
    default:
        "Other Error: \(error.localizedDescription)"
    }
}
