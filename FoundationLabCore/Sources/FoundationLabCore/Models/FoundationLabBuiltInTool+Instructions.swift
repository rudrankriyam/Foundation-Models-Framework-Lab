import Foundation
import FoundationModels

extension FoundationLabBuiltInTool {
    public var needsCurrentDate: Bool {
        self == .calendar || self == .reminders || self == .health
    }

    /// True when the first message is about to be sent, so its session should start with the current date and time.
    /// An open conversation keeps its session, because a new one would forget what was said.
    public static func needsDateRefresh(for tools: [FoundationLabBuiltInTool], before transcript: Transcript) -> Bool {
        tools.contains(where: \.needsCurrentDate) && !transcript.contains {
            if case .prompt = $0 { true } else { false }
        }
    }

    /// Returns session instructions that also state the current date, time zone, and locale when a selected tool needs them,
    /// and the days to ask the health tool for.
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
        return FoundationModelsPromptSupport.combinedSystemPrompt([
            instructions,
            dateContext,
            tools.contains(.health)
                ? FoundationModelsHealthDataQuerier.dayInstructions(on: date, timeZoneIdentifier: timeZone.identifier)
                : nil
        ]) ?? dateContext
    }
}
