import Foundation
import FoundationModelsTools
import FoundationModelsKit

public struct FoundationModelsCalendarQuerier: CalendarQuerying {
    private let toolInvoker: FoundationModelsToolInvoker

    public init(toolInvoker: FoundationModelsToolInvoker = FoundationModelsToolInvoker()) {
        self.toolInvoker = toolInvoker
    }

    public func queryCalendar(for request: QueryCalendarRequest) async throws -> FoundationModelTextGenerationResult {
        let query = request.query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else {
            throw FoundationLabCoreError.invalidRequest("Missing query")
        }

        let localeIdentifier = request.context.localeIdentifier ?? Locale.current.identifier
        let contextualInstructions = FoundationModelsPromptSupport.dateContextInstructions(
            date: request.referenceDate,
            timeZone: FoundationModelsPromptSupport.resolvedTimeZone(identifier: request.timeZoneIdentifier),
            localeIdentifier: localeIdentifier
        )

        let service = EventKitCalendarService()
        return try await toolInvoker.respond(
            to: query,
            using: CalendarReadTool(service: service),
            systemPrompt: FoundationModelsPromptSupport.combinedSystemPrompt([
                request.systemPrompt,
                contextualInstructions
            ]),
            modelUseCase: request.modelUseCase,
            guardrails: request.guardrails
        )
    }
}
