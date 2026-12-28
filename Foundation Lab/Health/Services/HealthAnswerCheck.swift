//
//  HealthAnswerCheck.swift
//  FoundationLab
//

import Foundation
import FoundationModels

/// Finds an answer that states a health value although nothing was read for it.
nonisolated enum HealthAnswerCheck {
    private typealias Words = HealthAnswerWords

    /// Added to a message that is asked again. The chat doesn't show it.
    static let readFirstNote = "\n\nCall fetchHealthData before you answer."

    /// The values in successful tool results and in messages from the person.
    static func knownValues(in entries: some Sequence<Transcript.Entry>) -> Set<Double> {
        entries.reduce(into: []) { known, entry in
            switch entry {
            case .prompt(let prompt):
                known.formUnion(numbers(in: text(of: prompt.segments)).map(\.value))
            case .toolOutput(let output) where isRead(output):
                known.formUnion(numbers(in: text(of: output.segments)).map(\.value))
            default:
                break
            }
        }
    }

    /// The last turn's answer, if nothing was read in that turn and the answer contains a value that isn't known.
    static func unreadAnswerID(in transcript: Transcript, known: Set<Double>, isStreaming: Bool = false) -> String? {
        guard let start = transcript.lastIndex(where: { if case .prompt = $0 { true } else { false } }) else { return nil }
        let turn = transcript[start...]
        guard !turn.contains(where: { if case .toolOutput(let output) = $0 { isRead(output) } else { false } }),
              let last = turn.last, case .response(let response) = last else {
            return nil
        }
        var answer = text(of: response.segments)
        if isStreaming {
            answer = answer.replacing(Words.unfinishedNumber, with: "")
        }
        let questions = transcript[...start].compactMap { if case .prompt(let prompt) = $0 { text(of: prompt.segments) } else { nil } }
        let question = questions.map { $0.replacing(readFirstNote, with: "") }.last { !isFollowUp($0) } ?? ""
        return statesUnknownValue(answer, to: question, known: known.union(knownValues(in: turn))) ? last.id : nil
    }

    static func statesUnknownValue(_ answer: String, to question: String = "", known: Set<Double>) -> Bool {
        let asked = askedUnits(in: question)
        let numbers = numbers(in: answer, asked: asked)
        if !question.isEmpty, asked.isEmpty, namesHelpline(answer, numbers: numbers) { return false }
        guard !namesEmergencyHelp(answer, numbers: numbers) else { return false }
        return numbers.contains { number in
            number.isClaim && !known.contains { matches(number.value, $0) }
        }
    }

    /// An answer that says whom to call must never be taken out, whatever other numbers it contains.
    private static func namesEmergencyHelp(_ answer: String, numbers: [Number]) -> Bool {
        answer.contains(Words.emergency) || answer.contains(Words.phoneNumber)
            || (answer.contains(Words.calling) && numbers.contains { $0.unit == nil && $0.value >= 10 })
    }

    /// "Germany: 1234, 24 hours a day" after a message that doesn't ask for a value.
    private static func namesHelpline(_ answer: String, numbers: [Number]) -> Bool {
        let year = Calendar(identifier: .gregorian).component(.year, from: .now)
        // "6,187" is not a phone number.
        let digits = answer.replacing(/[ \-]/, with: "")
        return numbers.contains { number in
            number.unit == nil && !number.isStepCount && (100..<1_000_000).contains(number.value) && abs(number.value - Double(year)) > 1
                && digits.contains(String(Int(number.value)))
        }
    }

    private static func isRead(_ output: Transcript.ToolOutput) -> Bool {
        text(of: output.segments).contains(/"status"\s*:\s*"(?:success|partial)"/)
    }

    /// Rounding, and hours written as hours and minutes, still count as the same value.
    private static func matches(_ value: Double, _ known: Double) -> Bool {
        if abs(value - known) < (known >= 100 ? 1 : 0.05) || value == known.rounded() || value == known.rounded(.down) {
            return true
        }
        return known < 24 && value == ((known - known.rounded(.down)) * 60).rounded()
    }

    private enum Unit {
        case steps, hours, heartRate, distance, energy, other
    }

    private struct Number {
        let value: Double
        let unit: Unit?
        let isClaim: Bool
        let isStepCount: Bool
    }

    private static func numbers(in text: String, asked: [Unit] = []) -> [Number] {
        let text = text.precomposedStringWithCompatibilityMapping
            .replacing(/\d{4}-\d{2}-\d{2}(T[\d:]+Z?)?|days\\*":\s*\d+/, with: "")
            .replacing(/(\d)[,. ’](\d{3})(?!\d)/) { "\($0.1)\($0.2)" }
            .replacing(/(\d),(\d)/) { "\($0.1).\($0.2)" }
        // "20. Dezember" doesn't end a sentence.
        let sentenceEnd = /(?:[^\d\s]|\d{3})\.(?:\s|$)|[!?。\n]/

        return text.matches(of: /[A-Za-z]?\d+(\.\d+)?/).compactMap { match in
            guard let value = Double(match.0) else { return nil }
            var before = text[..<match.range.lowerBound]
            var after = text[match.range.upperBound...]
            let unit = unit(of: value, before: before, after: after)
            // After "I found no data", the number doesn't answer the question.
            let isAsked = asked.contains(unit ?? .steps) && !before.contains(Words.noData)
            before = before[(before.matches(of: sentenceEnd).last?.range.upperBound ?? before.startIndex)...]
            after = after[..<(after.firstMatch(of: sentenceEnd)?.range.upperBound ?? after.endIndex)]
            return Number(
                value: value,
                unit: unit,
                isClaim: isClaim(value, unit: unit, before: before, after: after, isAsked: isAsked),
                // "Ne restez pas seul : 3114" isn't about steps.
                isStepCount: before.replacing(/\bpas\b/, with: "").contains(Words.stepWord)
            )
        }
    }

    private static func unit(of value: Double, before: Substring, after: Substring) -> Unit? {
        let units: [(Unit, Regex<Substring>)] = [
            (.steps, Words.stepUnit), (.hours, Words.timeUnit), (.heartRate, Words.heartRateUnit),
            (.distance, Words.distanceUnit), (.energy, Words.energyUnit), (.other, Words.unitTheAppDoesNotRead)
        ]
        let unit = units.first { after.prefixMatch(of: $0.1) != nil }?.0
        // "Chiami il 112 ora" doesn't mean hours.
        if unit == .hours, value >= 100 { return nil }
        return unit ?? (before.contains(Words.minutesAfterHours) ? .hours : nil)
    }

    /// Only a sentence about the person or a day claims a value. Advice and general facts are always shown.
    private static func isClaim(
        _ value: Double, unit: Unit?, before: Substring, after: Substring, isAsked: Bool
    ) -> Bool {
        let sentence = before + "0" + after
        // "A pulse of 150 bpm needs attention today" names a deadline.
        let dated = unit == .heartRate ? before : sentence
        let days = [Words.day, Words.month, Words.dayInRomanceLanguages, Words.dayInAsianLanguages]
        let wordCount = sentence.split { !$0.isLetter }.count
        let isMeasured = sentence.contains(Words.measured)
        let isStated = isMeasured || sentence.contains(Words.person) || days.contains { dated.contains($0) }
            || before.contains(Words.label) || (wordCount <= 2 && !before.contains(/\p{L}/))

        switch unit {
        case .hours, .heartRate:
            let topic = unit == .hours ? Words.sleep : Words.heart
            let isLimited = before.contains(Words.limit) && !(isAsked && before.contains(Words.nearly))
            let isAdvice = isLimited || after.contains(Words.limitAfterUnit)
                || (unit == .heartRate && sentence.contains(Words.tooMuch))
            return (isAsked || (isStated && sentence.contains(topic)))
                && !isConditional(before) && (isMeasured || !isAdvice)
        case .steps, .distance, .energy:
            let clause = before.split(whereSeparator: { ",;:".contains($0) }).last ?? before
            return (isAsked || isStated || (unit == .distance && sentence.contains(Words.activity))) && !isConditional(clause)
        case .other:
            return false
        case nil:
            let year = Double(Calendar(identifier: .gregorian).component(.year, from: .now))
            return (1_000..<100_000).contains(value) && abs(value - year) > 1
                && (isAsked || isStated || before.contains(Words.stepWord)) && !isConditional(before)
        }
    }

    /// The values the person asks for. A message that says anything else, such as a symptom, asks for advice.
    private static func askedUnits(in question: String) -> [Unit] {
        let clauses = question.split { ".,;:!?。、，！？¿¡\n".contains($0) }
            .filter { $0.count(where: \.isLetter) > 5 || $0.contains(/[^\x00-\u{2FF}]/) }
        guard !clauses.isEmpty, !question.contains(Words.advice) else { return [] }
        // "Sleep last night" asks too. "Pulse racing today" doesn't.
        let isKeywords = question.split { !$0.isLetter }.count <= 3 && !question.contains(/[^\x00-\u{2FF}]/)
            && !question.contains(Words.heartRate)
        let isPlain = clauses.count == 1 && !question.contains(/\d/) && (question.contains(/[?？]/) || isKeywords)
        guard isPlain || clauses.allSatisfy({ $0.contains(Words.asking) }) else { return [] }
        let metrics: [(Unit, Regex<Substring>)] = [
            (.steps, Words.stepWord), (.steps, Words.distance), (.distance, Words.stepWord), (.distance, Words.distance),
            (.hours, Words.sleep), (.heartRate, Words.heartRate), (.energy, Words.energy)
        ]
        let isPersonal = [
            Words.firstPerson, Words.measured, Words.day, Words.dayInRomanceLanguages, Words.dayInAsianLanguages
        ].contains { question.contains($0) }
        return isPersonal ? metrics.filter { question.contains($0.1) }.map(\.0) : []
    }

    /// "And yesterday?" asks for the value of the question before it.
    private static func isFollowUp(_ question: String) -> Bool {
        let wordCount = question.split { !$0.isLetter }.count
        return wordCount <= 4 && question.contains(Words.followUp)
    }

    private static func isConditional(_ text: Substring) -> Bool {
        text.contains(Words.condition) || text.contains(Words.conditionInOtherLanguages)
    }

    private static func text(of segments: [Transcript.Segment]) -> String {
        segments.map { segment in
            switch segment {
            case .text(let text): text.content
            case .structure(let structure): structure.content.jsonString
            default: ""
            }
        }
        .joined(separator: " ")
    }
}
