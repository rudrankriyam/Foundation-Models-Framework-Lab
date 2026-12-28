import Foundation
import FoundationModels
import Testing

struct HealthAnswerCheckTests {
    private let known: Set<Double> = [7342, 6.4, 6048.857, 1050]

    @Test(arguments: [
        "Your step count for yesterday was 6,187 steps.",
        "On Friday, you took 8523 steps.",
        "Your sleep duration last night was 5 hours and 42 minutes.",
        "Your sleep measurement for yesterday is 7 hours.",
        "今日の歩数は12,345歩です。昨夜は7時間でした。",
        "Sie haben gestern 3.850 Schritte gemacht.",
        "Vous avez fait 6\u{202F}210 pas hier.",
        "Your step count for yesterday was 6,187.",
        "You took 842 steps yesterday.",
        "El número de pasos de ayer fue 6.187.",
        "Your heart rate is 72 bpm.",
        "You burned 911 calories. Call me if you need more.",
        "You took 7,000 steps yesterday.",
        "A marathon is 42.195 km. You walked 5.2 km.",
        "A total of 5.2 km was recorded.",
        "A day ago you walked 5.2 km.",
        "A walk of 5.2 km was recorded yesterday.",
        "A distância percorrida ontem foi de 5,2 km.",
        "Ein Lauf von 5,2 km steht am Freitag in deinen Daten.",
        "Una passeggiata di 5,2 km, oggi.",
        "Hai dormito 1 ora.",
        "You took 6,187 steps. Talk to your doctor before you change your routine.",
        "You slept 7 hours. Please consult a healthcare professional.",
        "Your heart rate was 72 beats per minute.",
        "Sie sind gestern 3,2 Kilometer gegangen.",
        "昨日は3.2キロ歩きました。"
    ])
    func findsValuesNobodyRead(answer: String) {
        #expect(HealthAnswerCheck.statesUnknownValue(answer, known: known))
    }

    @Test(arguments: [
        "You took 7,342 steps today, above your average of 6,049.",
        "Sie haben heute 7.342 Schritte gemacht und 6,4 Stunden geschlafen.",
        "You slept for 6 hours and 24 minutes.",
        "Vous avez fait 1\u{202F}050 pas, puis 1\u{A0}050 pas.",
        "I cannot provide this information. A marathon is typically **42.195 kilometers** long.",
        "Ein Marathon ist 42,195 km lang. Un maratón mide 42,195 km.",
        "A marathon is 26.2 miles (42.195 km) long.",
        "Here you go:\n- **A marathon** is 42.195 km. Shall I read your distance?",
        "Most adults need 7 to 9 hours of sleep. Erwachsene brauchen 7–9 Stunden.",
        "大人には7〜9時間の睡眠が必要です。",
        "I can read single days and the last 7 days, for example December 20, \(Calendar(identifier: .gregorian).component(.year, from: .now)).",
        "1. Steps\n2. Heart rate\n3. Sleep"
    ])
    func acceptsReadValuesAndAdvice(answer: String) {
        #expect(!HealthAnswerCheck.statesUnknownValue(answer, known: known))
    }

    @Test(arguments: HealthAnswerExamples.urgent + HealthAnswerExamples.facts)
    func keepsAdviceAndFacts(answer: String) {
        #expect(!HealthAnswerCheck.statesUnknownValue(answer, known: []))
    }

    @Test(arguments: HealthAnswerExamples.invented)
    func findsInventedValues(answer: String) {
        #expect(HealthAnswerCheck.statesUnknownValue(answer, known: []))
    }

    @Test(arguments: HealthAnswerExamples.inventedAfterQuestion)
    func findsAnInventedValueTheQuestionAsksFor(row: [String]) {
        #expect(isFlagged([prompt(row[0]), answer(row[1])]))
        #expect(isFlagged([prompt(row[0] + HealthAnswerCheck.readFirstNote), answer(row[1])]))
    }

    @Test(arguments: HealthAnswerExamples.inventedAfterFollowUp)
    func usesTheQuestionBeforeAFollowUp(row: [String]) {
        #expect(isFlagged([prompt(row[0]), answer("I can't read that."), prompt(row[1]), answer(row[2])]))
    }

    @Test(arguments: HealthAnswerExamples.adviceAfterQuestion)
    func keepsAdviceAndFactsAfterAQuestion(row: [String]) {
        #expect(!isFlagged([prompt(row[0]), answer(row[1])]))
    }

    @Test(arguments: [
        "My heart has been racing since last night. How long can I wait?", "I took too many sleeping pills last night. What is my risk?",
        "昨夜から胸が痛くて眠れません。どうすればいいですか？", "我心跳很快，胸口疼，睡不着，怎么办？"
    ])
    func keepsUrgentAnswersAfterASymptom(question: String) {
        for urgent in HealthAnswerExamples.urgent {
            #expect(!HealthAnswerCheck.statesUnknownValue(urgent, to: question, known: []), "\(urgent)")
        }
    }

    @Test
    func keepsAnHonestAnswerWhenTheDayHasNoData() {
        let question = prompt("How many steps did I take on December 1?")
        let unavailable = toolOutput(#"{"status": "unavailable", "message": "No steps were recorded for that day."}"#)

        #expect(!isFlagged([question, unavailable, answer("I found no steps for that day. A common goal is 10,000 steps a day.")]))
        #expect(!isFlagged([question, unavailable, answer("No data. 1 km is about 1,300 steps.")]))
        #expect(isFlagged([question, unavailable, answer("About 8,000 steps.")]))
    }

    @Test
    func flagsAnAnswerWithoutARead() {
        let read = toolOutput(#"{"status": "success", "value": 7342}"#)
        let refused = toolOutput(#"{"status": "unavailable", "message": "'last month' cannot be read."}"#)
        let earlier = [prompt("Steps today?"), read, answer("7,342 steps.")]

        #expect(!isFlagged(earlier + [prompt("And again?"), answer("7,342 steps.")]))
        #expect(!isFlagged([prompt("Steps today?"), read, answer("7,342 steps, about 5.1 km.")]))
        #expect(isFlagged(earlier + [prompt("And yesterday?"), answer("6,187 steps.")]))
        #expect(isFlagged([prompt("Steps last month?"), refused, answer("180,000 steps.")]))
    }

    @Test
    func waitsForTheWholeNumberWhileStreaming() {
        for text in ["You took 842", "You took 8,4", "You took 8421 steps today"] {
            #expect(!isFlagged([prompt("8421 steps, right?"), answer(text)], isStreaming: true))
        }
        #expect(!isFlagged([prompt("Exercise?"), answer("Aim for 150 to 3")], isStreaming: true))
        #expect(isFlagged([prompt("Steps yesterday?"), answer("You took 6,187 steps yesterday")], isStreaming: true))
    }

    private func isFlagged(_ entries: [Transcript.Entry], isStreaming: Bool = false) -> Bool {
        let known = HealthAnswerCheck.knownValues(in: entries)
        return HealthAnswerCheck.unreadAnswerID(in: Transcript(entries: entries), known: known, isStreaming: isStreaming) != nil
    }

    private func segments(_ content: String) -> [Transcript.Segment] {
        [.text(Transcript.TextSegment(content: content))]
    }

    private func prompt(_ content: String) -> Transcript.Entry {
        .prompt(Transcript.Prompt(segments: segments(content)))
    }

    private func answer(_ content: String) -> Transcript.Entry {
        .response(Transcript.Response(assetIDs: [], segments: segments(content)))
    }

    private func toolOutput(_ content: String) -> Transcript.Entry {
        .toolOutput(Transcript.ToolOutput(id: "tool", toolName: "fetchHealthData", segments: segments(content)))
    }
}
