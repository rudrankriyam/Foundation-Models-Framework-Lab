import Foundation
import FoundationModels
import FoundationModelsKit

extension FoundationModelsToolInvoker {
    /// Answers only after the tool has run, or returns `nil`. Without a tool call the model can make up the answer.
    func respondAfterToolCall<ToolType: Tool>(
        to prompt: String,
        using tool: ToolType,
        systemPrompt: String,
        modelUseCase: FoundationModelUseCase,
        guardrails: FoundationModelGuardrails?
    ) async throws -> FoundationModelTextGenerationResult? {
        let model = SystemLanguageModel(
            useCase: modelUseCase.foundationModelsValue,
            guardrails: (guardrails ?? .default).foundationModelsValue
        )

        return try await Self.firstAnswerAfterToolCall {
            let session: LanguageModelSession
            if #available(iOS 27.0, macOS 27.0, visionOS 27.0, watchOS 27.0, *) {
                session = LanguageModelSession(
                    profile: RequiredToolProfile(model: model, tool: tool, instructions: systemPrompt)
                )
            } else {
                session = LanguageModelSession(model: model, tools: [tool], instructions: systemPrompt)
            }
            let content = try await session.respond(to: prompt).content
            let result = FoundationModelTextGenerationResult(
                content: content,
                metadata: FoundationModelExecutionMetadata(
                    provider: "Foundation Models",
                    tokenCount: await session.transcript.tokenCount(using: model)
                )
            )
            return (result, session.transcript)
        }
    }

    /// Asks a second time, in a new session, when the first answer came without a tool call.
    static func firstAnswerAfterToolCall(
        _ answer: () async throws -> (FoundationModelTextGenerationResult, Transcript)
    ) async throws -> FoundationModelTextGenerationResult? {
        for _ in 0..<2 {
            let (result, transcript) = try await answer()
            if transcript.contains(where: { if case .toolOutput = $0 { true } else { false } }) {
                return result
            }
        }
        return nil
    }
}

@available(iOS 27.0, macOS 27.0, visionOS 27.0, watchOS 27.0, *)
private extension SessionPropertyValues {
    @SessionPropertyEntry
    var requiredToolCallCount = 0
}

/// Requires the first tool call only. A session that always requires one never answers.
@available(iOS 27.0, macOS 27.0, visionOS 27.0, watchOS 27.0, *)
private struct RequiredToolProfile<ToolType: Tool>: LanguageModelSession.DynamicProfile {
    let model: SystemLanguageModel
    let tool: ToolType
    let instructions: String

    @SessionProperty(\.requiredToolCallCount)
    private var callCount

    init(model: SystemLanguageModel, tool: ToolType, instructions: String) {
        self.model = model
        self.tool = tool
        self.instructions = instructions
    }

    var body: some LanguageModelSession.DynamicProfile {
        LanguageModelSession.Profile {
            Instructions(instructions)
            tool
        }
        .model(model)
        .toolCallingMode(callCount == 0 ? .required : .allowed)
        .onToolCall { callCount += 1 }
    }
}
