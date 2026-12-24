import FoundationModels
import FoundationModelsKit
import Testing
@testable import FoundationLabCore

struct AnswerAfterToolCallTests {
    private static let madeUp = (FoundationModelTextGenerationResult(content: "8 hours"), Transcript())
    private static let measured = (
        FoundationModelTextGenerationResult(content: "7.5 hours"),
        Transcript(entries: [.toolOutput(.init(id: "1", toolName: "accessHealth", segments: []))])
    )

    @Test func asksAgainWhenTheToolWasNotCalled() async throws {
        var answers = [Self.madeUp, Self.measured]
        let result = try await FoundationModelsToolInvoker.firstAnswerAfterToolCall { answers.removeFirst() }
        #expect(result?.content == "7.5 hours")
    }

    @Test func neverReturnsAnAnswerWithoutAToolCall() async throws {
        var answers = [Self.madeUp, Self.madeUp, Self.measured]
        let result = try await FoundationModelsToolInvoker.firstAnswerAfterToolCall { answers.removeFirst() }
        #expect(result == nil)
        #expect(answers.count == 1)
    }
}
