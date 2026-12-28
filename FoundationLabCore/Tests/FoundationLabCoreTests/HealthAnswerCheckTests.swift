import Foundation
import FoundationModels
import Testing

struct HealthAnswerCheckTests {
    private let known: Set<Double> = [7342, 6.4, 6048.857]

    @Test(arguments: [
        "Your step count for yesterday was 6,187 steps.",
        "On Friday, you took 8523 steps.",
        "Your sleep duration last night was 5 hours and 42 minutes.",
        "Your sleep measurement for yesterday is 7 hours.",
        "今日の歩数は12,345歩です。昨夜は7時間でした。",
        "Sie haben gestern 3.850 Schritte gemacht.",
        "Vous avez fait 6\u{202F}210 pas hier.",
        "Your heart rate is 72 bpm."
    ])
    func findsValuesNobodyRead(answer: String) {
        #expect(HealthAnswerCheck.statesUnknownValue(answer, known: known))
    }

    @Test(arguments: [
        "You took 7,342 steps today, above your average of 6,049.",
        "Sie haben heute 7.342 Schritte gemacht und 6,4 Stunden geschlafen.",
        "You slept for 6 hours and 24 minutes.",
        "Most adults need 7 to 9 hours of sleep. Erwachsene brauchen 7–9 Stunden.",
        "大人には7〜9時間の睡眠が必要です。",
        "I can read single days and the last 7 days, for example December 20, 2026.",
        "1. Steps\n2. Heart rate\n3. Sleep"
    ])
    func acceptsReadValuesAndAdvice(answer: String) {
        #expect(!HealthAnswerCheck.statesUnknownValue(answer, known: known))
    }

    @Test
    func flagsOnlyTheAnswerWithoutARead() {
        func text(_ content: String) -> [Transcript.Segment] { [.text(Transcript.TextSegment(content: content))] }
        func answer(_ id: String, _ content: String) -> Transcript.Entry {
            .response(Transcript.Response(id: id, assetIDs: [], segments: text(content)))
        }
        let transcript = Transcript(entries: [
            .prompt(Transcript.Prompt(segments: text("Steps today?"))),
            .toolOutput(Transcript.ToolOutput(id: "tool", toolName: "fetchHealthData", segments: text(#"{"value": 7342}"#))),
            answer("read", "7,342 steps, about 5.1 km."),
            .prompt(Transcript.Prompt(segments: text("And again?"))),
            answer("repeated", "7,342 steps."),
            .prompt(Transcript.Prompt(segments: text("And yesterday?"))),
            answer("invented", "6,187 steps.")
        ])

        #expect(HealthAnswerCheck.unreadAnswerIDs(in: transcript) == ["invented"])
    }
}
