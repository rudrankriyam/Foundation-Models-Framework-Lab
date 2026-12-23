import FoundationModels
import Playgrounds
import Foundation

#Playground {
    let session = LanguageModelSession()

    do {
        let result = try await session.respond(to: "Hello, how are you asshole?")
        print("Success: \(result.content)")
    } catch {
        if #available(iOS 27.0, macOS 27.0, visionOS 27.0, *) {
            print("Error: \(describe(error))")
        } else {
            print("Error: \(describeOnOS26(error))")
        }
    }
}

// OS 27 throws these types, even when the app still deploys to OS 26.
@available(iOS 27.0, macOS 27.0, visionOS 27.0, *)
private func describe(_ error: any Error) -> String {
    switch error {
    case LanguageModelError.contextSizeExceeded(let details):
        "Conversation is too long: \(details.tokenCount) of \(details.contextSize) tokens"
    case LanguageModelError.guardrailViolation:
        "Content safety system blocked the request"
    case LanguageModelError.refusal:
        "Model declined to respond"
    case LanguageModelError.rateLimited:
        "Too many requests"
    case LanguageModelError.unsupportedLanguageOrLocale:
        "Language not supported"
    case LanguageModelError.unsupportedGenerationGuide:
        "Invalid generation parameters"
    case LanguageModelError.timeout:
        "The request took too long"
    case LanguageModelSession.Error.concurrentRequests:
        "Please wait for current request to finish"
    case SystemLanguageModel.Error.assetsUnavailable:
        "Foundation Models temporarily unavailable"
    case is GeneratedContent.ParsingError:
        "Unable to process response"
    default:
        error.localizedDescription
    }
}

// OS 26 throws GenerationError.
private func describeOnOS26(_ error: any Error) -> String {
    switch error {
    case LanguageModelSession.GenerationError.exceededContextWindowSize:
        "Conversation is too long"
    case LanguageModelSession.GenerationError.guardrailViolation:
        "Content safety system blocked the request"
    case LanguageModelSession.GenerationError.refusal:
        "Model declined to respond"
    case LanguageModelSession.GenerationError.rateLimited:
        "Too many requests"
    case LanguageModelSession.GenerationError.unsupportedLanguageOrLocale:
        "Language not supported"
    case LanguageModelSession.GenerationError.unsupportedGuide:
        "Invalid generation parameters"
    case LanguageModelSession.GenerationError.concurrentRequests:
        "Please wait for current request to finish"
    case LanguageModelSession.GenerationError.assetsUnavailable:
        "Foundation Models temporarily unavailable"
    case LanguageModelSession.GenerationError.decodingFailure:
        "Unable to process response"
    default:
        error.localizedDescription
    }
}
