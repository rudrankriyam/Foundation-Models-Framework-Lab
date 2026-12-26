import Foundation
import FoundationLabCore
import FoundationModels
import Testing

struct FoundationLabBuiltInToolInstructionsTests {
    private let base = "Use the selected tool."
    private let date = Date(timeIntervalSince1970: 1_798_137_000)

    @Test(arguments: [FoundationLabBuiltInTool.calendar, .reminders, .health])
    func dateToolsReceiveTheLocalDate(tool: FoundationLabBuiltInTool) throws {
        let instructions = FoundationLabBuiltInTool.sessionInstructions(
            base,
            for: [.weather, tool],
            date: date,
            timeZone: try #require(TimeZone(identifier: "Asia/Kolkata")),
            locale: Locale(identifier: "th_TH")
        )

        #expect(instructions.hasPrefix(base))
        #expect(instructions.contains("Friday, 2026-12-25T00:00:00"))
        #expect(instructions.contains("Asia/Kolkata"))
        #expect(instructions.contains("th_TH"))
    }

    @Test func healthToolReceivesTheDaysToAskFor() throws {
        let instructions = FoundationLabBuiltInTool.sessionInstructions(
            base,
            for: [.health],
            date: date,
            timeZone: try #require(TimeZone(identifier: "Asia/Kolkata"))
        )

        #expect(instructions.contains("Today and last night's sleep: 2026-12-25 to 2026-12-25."))
        #expect(instructions.contains("Last 7 days: 2026-12-19 to 2026-12-25."))
    }

    @Test func openConversationKeepsItsSession() {
        let instructions = Transcript.Entry.instructions(.init(segments: [], toolDefinitions: []))
        let prompt = Transcript.Entry.prompt(.init(segments: [.text(.init(content: "Remind me tomorrow"))]))
        let newSession = Transcript(entries: [instructions])

        #expect(FoundationLabBuiltInTool.needsDateRefresh(for: [.reminders], before: newSession))
        #expect(!FoundationLabBuiltInTool.needsDateRefresh(for: [.weather], before: newSession))
        #expect(!FoundationLabBuiltInTool.needsDateRefresh(
            for: [.reminders],
            before: Transcript(entries: [instructions, prompt])
        ))
    }

    @Test func otherToolsKeepTheInstructionsUnchanged() {
        #expect(FoundationLabBuiltInTool.sessionInstructions(base, for: [.weather, .music]) == base)
    }
}
