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
        "Most adults need 7 to 9 hours of sleep. Erwachsene brauchen 7–9 Stunden.",
        "大人には7〜9時間の睡眠が必要です。",
        "I can read single days and the last 7 days, for example December 20, \(Calendar(identifier: .gregorian).component(.year, from: .now)).",
        "1. Steps\n2. Heart rate\n3. Sleep"
    ])
    func acceptsReadValuesAndAdvice(answer: String) {
        #expect(!HealthAnswerCheck.statesUnknownValue(answer, known: known))
    }

    @Test(arguments: [
        "If you have chest pain, call 911 now.",
        "Contact 988 for support.",
        "Please see a doctor right away, especially if the pain lasts more than 5 minutes.",
        "Go to the hospital if your heart rate stays above 120 bpm.",
        "Gehen Sie zum Arzt, wenn der Puls über 120 bpm bleibt.",
        "Consultez un médecin si la fièvre dure plus de 48 heures.",
        "Acuda a un médico si el dolor dura más de 2 horas.",
        "2時間以上続く場合は、すぐに病院を受診してください。",
        "如果持续超过2小时，请立即就医。",
        "2시간 이상 지속되면 병원에 가세요.",
        "Acuda a urgencias si dura más de 2 horas.",
        "Gehen Sie in die Notaufnahme, wenn es länger als 2 Stunden dauert.",
        "Go to A&E or a clinic if it lasts more than 2 hours.",
        "See a doctor if it lasts more than 2 hours.",
        "Vada dal medico se il dolore dura più di 1 ora.",
        "Rest for 15 minutes and drink some water.",
        "If it lasts more than 2 hours, call 000.",
        "In Australia, dial triple zero if it lasts more than 2 hours.",
        "Text HOME to 741741.",
        "Línea de la vida: 800 911 2000.",
        "If the pain lasts more than 5 minutes, call 911. Your heart rate was 120 bpm.",
        "Appelez le 15 si la douleur dure plus de 5 minutes.",
        "Chiami l'1 1 2 ora.",
        "Sie erreichen die Beratung unter +49 800 1110111.",
        "Bei starken Brustschmerzen rufen Sie sofort die 112 an. Der ärztliche Bereitschaftsdienst hat die Nummer 116 117.",
        "Rufen Sie in Österreich 1450 an.",
        "Chiami il 112 ora.",
        "Appelez le 15 ou le 112. Le numéro 3114 est aussi disponible.",
        "Llame al 112 de inmediato.",
        "Ligue para o 192 agora.",
        "すぐに119番に電話してください。",
        "请立即拨打120。",
        "지금 바로 119에 전화하세요.",
        "Call 1-800-273-8255 or 0800 1110111."
    ])
    func keepsEmergencyNumbers(answer: String) {
        #expect(!HealthAnswerCheck.statesUnknownValue(answer, known: []))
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
