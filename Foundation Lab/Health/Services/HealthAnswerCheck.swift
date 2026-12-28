//
//  HealthAnswerCheck.swift
//  FoundationLab
//

import Foundation
import FoundationModels

/// Finds an answer that states a health value although nothing was read for it.
nonisolated enum HealthAnswerCheck {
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
            answer = answer.replacing(unfinishedNumber, with: "")
        }
        return statesUnknownValue(answer, known: known.union(knownValues(in: turn))) ? last.id : nil
    }

    static func statesUnknownValue(_ answer: String, known: Set<Double>) -> Bool {
        numbers(in: answer).contains { number in
            number.isHealthValue && !known.contains { matches(number.value, $0) }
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

    private struct Number {
        let value: Double
        let isHealthValue: Bool
    }

    private static func numbers(in text: String) -> [Number] {
        let text = text.precomposedStringWithCompatibilityMapping
            .replacing(/\d{4}-\d{2}-\d{2}(T[\d:]+Z?)?|days\\*":\s*\d+/, with: "")
            .replacing(/(\d)[,. ’](\d{3})(?!\d)/) { "\($0.1)\($0.2)" }
            .replacing(/(\d),(\d)/) { "\($0.1).\($0.2)" }
        let namesPhone = text.contains(phone)
        let year = Double(Calendar(identifier: .gregorian).component(.year, from: .now))

        return text.matches(of: /[A-Za-z]?\d+(\.\d+)?/).compactMap { match in
            guard let value = Double(match.0) else { return nil }
            let isRange = text[..<match.range.lowerBound].contains(rangeStart) || text[match.range.upperBound...].contains(rangeEnd)
            let rest = text[match.range.upperBound...]
            let hasUnit = [stepUnit, timeUnit, otherUnit, heartRateUnit].contains { rest.prefixMatch(of: $0) != nil }
            // An emergency number must never be taken for a value.
            let isPhoneNumber = namesPhone && (!hasUnit || (100..<1_000).contains(value))
            let isLarge = value >= 1_000 && abs(value - year) > 1
            return Number(
                value: value,
                isHealthValue: !isRange && !isPhoneNumber && (isLarge || (hasUnit && value != 24))
            )
        }
    }

    // General advice such as "7 to 9 hours" is a range. Measurements are single values.
    private static var rangeStart: Regex<(Substring, Substring)> {
        /\d\s*(-|–|—|~|〜|to|bis|a|à|e|and|und|y|et|から|到|至|에서)\s*$/
    }
    private static var rangeEnd: Regex<(Substring, Substring)> {
        /^\s*(-|–|—|~|〜|to|bis|a|à|から|到|至|에서)\s*\d/
    }
    private static var phone: Regex<Substring> {
        /\b(?:call|dial|phone|hotline|ruf|anruf|notruf|appel|urgence|llam|emergen[cz]|chiam|ligue|ligar|emergênc)|電話|救急|[拨撥]打|急救|电话|전화|응급/
            .ignoresCase()
    }
    private static var stepUnit: Regex<Substring> {
        /[\s*]*(?:steps?\b|schritte?|pas\b|pasos?\b|passi\b|passos?\b|歩|步|걸음|보)/
            .ignoresCase()
    }
    private static var timeUnit: Regex<Substring> {
        /[\s*]*(?:h\b|hours?|hrs?|min|stunden?|heures?|horas?|or[ae]\b|時間|小时|小時|시간|분|分)/
            .ignoresCase()
    }
    private static var otherUnit: Regex<Substring> {
        /[\s*]*(?:km|(?:k|ch|qu)il[oóôò]m[eèéê]t|キロ|公里|千米|킬로|mi\b|miles?|k?cal(?!l)|kal|カロリー|[千大]?卡|칼로리)/
            .ignoresCase()
    }
    private static var heartRateUnit: Regex<Substring> {
        /[\s*]*(?:bpm|beats|schl[aä]g|battements|latidos|battiti|batimentos|拍|[次回회]\/)/
            .ignoresCase()
    }
    /// The end of a streamed answer that can still turn into a longer number or a range.
    private static var unfinishedNumber: Regex<Substring> {
        /\d[\d.,\s’]*(?:\p{L}+\s*|[-–—~〜]\s*)?(?:\d[\d.,\s’]*\p{L}*)?$/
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
