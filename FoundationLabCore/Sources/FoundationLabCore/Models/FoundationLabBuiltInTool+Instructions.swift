import Foundation

extension FoundationLabBuiltInTool {
    public var needsCurrentDate: Bool {
        self == .calendar || self == .reminders
    }

    /// Returns session instructions that also state the current date, time zone, and locale when a selected tool needs them.
    public static func sessionInstructions(
        _ instructions: String,
        for tools: [FoundationLabBuiltInTool],
        date: Date = .now,
        timeZone: TimeZone = .current,
        locale: Locale = .current
    ) -> String {
        guard tools.contains(where: \.needsCurrentDate) else { return instructions }

        let dateContext = FoundationModelsPromptSupport.dateContextInstructions(
            date: date,
            timeZone: timeZone,
            localeIdentifier: locale.identifier
        )
        return FoundationModelsPromptSupport.combinedSystemPrompt([instructions, dateContext]) ?? dateContext
    }
}
