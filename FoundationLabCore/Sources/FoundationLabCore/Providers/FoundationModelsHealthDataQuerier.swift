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

        let (todayString, yesterdayString, weekAgoString) = Self.days(for: request)

        let healthPrompt = """
        \(query)

        Today's date is: \(todayString)

        Please use the Health tool (`accessHealth`) with the appropriate `dataType`, `startDate`, and `endDate`
        based on the query above.

        Important:
        - Do NOT include an `action` argument (the tool does not support it).
        - `dataType` must be one of: steps, heartRate, workouts, sleep, activeEnergy, distance.

        IMPORTANT: Pay attention to time periods in the query:
        - "today" means use startDate="\(todayString)" and endDate="\(todayString)"
        - "yesterday" means use startDate="\(yesterdayString)" and endDate="\(yesterdayString)"
        - "this week" means last 7 days: startDate="\(weekAgoString)" and endDate="\(todayString)"
        - If no time period specified, default to last 7 days: startDate="\(weekAgoString)" and endDate="\(todayString)"

        Examples:
        - steps today: dataType="steps", startDate="\(todayString)", endDate="\(todayString)"
        - heartRate (last 7 days): dataType="heartRate", startDate="\(weekAgoString)", endDate="\(todayString)"
        - workouts (last 7 days): dataType="workouts", startDate="\(weekAgoString)", endDate="\(todayString)"
        - sleep (last 7 days): dataType="sleep", startDate="\(weekAgoString)", endDate="\(todayString)"
        - activeEnergy (last 7 days): dataType="activeEnergy", startDate="\(weekAgoString)", endDate="\(todayString)"
        - distance (last 7 days): dataType="distance", startDate="\(weekAgoString)", endDate="\(todayString)"
        """

        return try await toolInvoker.respond(
            to: healthPrompt,
            using: HealthTool(),
            systemPrompt: request.systemPrompt,
            modelUseCase: request.modelUseCase,
            guardrails: request.guardrails
        )
    }

    /// The days as `YYYY-MM-DD`. The health tool includes the last day, so a week starts six days before today.
    static func days(for request: QueryHealthDataRequest) -> (today: String, yesterday: String, weekStart: String) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = FoundationModelsPromptSupport.resolvedTimeZone(identifier: request.timeZoneIdentifier)

        func day(_ offset: Int) -> String {
            let date = calendar.date(byAdding: .day, value: offset, to: request.referenceDate) ?? request.referenceDate
            return FoundationModelsPromptSupport.isoDayString(date, timeZoneIdentifier: request.timeZoneIdentifier)
        }
        return (day(0), day(-1), day(-6))
    }
}
