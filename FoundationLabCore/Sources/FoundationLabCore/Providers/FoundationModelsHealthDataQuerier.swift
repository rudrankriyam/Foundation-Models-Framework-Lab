import Foundation
import FoundationModelsTools
import FoundationModelsKit

public struct FoundationModelsHealthDataQuerier: HealthDataQuerying {
    private let toolInvoker: FoundationModelsToolInvoker

    public init(toolInvoker: FoundationModelsToolInvoker = FoundationModelsToolInvoker()) {
        self.toolInvoker = toolInvoker
    }

    public func queryHealthData(for request: QueryHealthDataRequest) async throws -> FoundationModelTextGenerationResult {
        let query = request.query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else {
            throw FoundationLabCoreError.invalidRequest("Missing query")
        }

        guard let result = try await toolInvoker.respondAfterToolCall(
            to: query,
            using: HealthTool(),
            systemPrompt: FoundationLabBuiltInTool.sessionInstructions(
                request.systemPrompt ?? "",
                for: [.health],
                date: request.referenceDate,
                timeZone: FoundationModelsPromptSupport.resolvedTimeZone(identifier: request.timeZoneIdentifier),
                locale: request.context.localeIdentifier.map(Locale.init(identifier:)) ?? .current
            ),
            modelUseCase: request.modelUseCase,
            guardrails: request.guardrails
        ) else {
            throw HealthDataNotReadError()
        }
        return result
    }

    /// The health tool counts a night of sleep on the day it ends.
    static func dayInstructions(on date: Date, timeZoneIdentifier: String) -> String {
        let (today, yesterday, weekStart) = days(on: date, timeZoneIdentifier: timeZoneIdentifier)
        return """
        Always pass startDate and endDate. Both days are included. Today and last night's sleep: \(today) to \(today). \
        Yesterday: \(yesterday) to \(yesterday). Last 7 days: \(weekStart) to \(today).
        """
    }

    /// The days as `YYYY-MM-DD`. The health tool includes the last day, so a week starts six days before today.
    static func days(
        on date: Date,
        timeZoneIdentifier: String
    ) -> (today: String, yesterday: String, weekStart: String) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = FoundationModelsPromptSupport.resolvedTimeZone(identifier: timeZoneIdentifier)

        func day(_ offset: Int) -> String {
            let day = calendar.date(byAdding: .day, value: offset, to: date) ?? date
            return FoundationModelsPromptSupport.isoDayString(day, timeZoneIdentifier: timeZoneIdentifier)
        }
        return (day(0), day(-1), day(-6))
    }
}
