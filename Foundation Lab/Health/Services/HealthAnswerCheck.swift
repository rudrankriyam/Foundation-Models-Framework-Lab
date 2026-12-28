//
//  HealthAnswerCheck.swift
//  FoundationLab
//

import Foundation
import FoundationModels

/// Finds answers that state a health value although nothing was read for them.
nonisolated enum HealthAnswerCheck {
    /// The responses that came without a tool call and contain a value that is neither in an earlier tool result
    /// nor in a message from the person.
    static func unreadAnswerIDs(in transcript: Transcript) -> Set<String> {
        var known: Set<Double> = []
        var hasReadInTurn = false
        var unreadIDs: Set<String> = []

        for entry in transcript {
            switch entry {
            case .prompt(let prompt):
                hasReadInTurn = false
                known.formUnion(numbers(in: text(of: prompt.segments)).map(\.value))
            case .toolOutput(let output):
                hasReadInTurn = true
                known.formUnion(numbers(in: text(of: output.segments)).map(\.value))
            case .response(let response) where !hasReadInTurn:
                if statesUnknownValue(text(of: response.segments), known: known) {
                    unreadIDs.insert(entry.id)
                }
            default:
                break
            }
        }
        return unreadIDs
    }

    static func statesUnknownValue(_ answer: String, known: Set<Double>) -> Bool {
        numbers(in: answer).contains { number in
            number.isHealthValue && !known.contains { matches(number.value, $0) }
        }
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
        let year = Double(Calendar(identifier: .gregorian).component(.year, from: .now))

        return text.matches(of: /[A-Za-z]?\d+(\.\d+)?/).compactMap { match in
            guard let value = Double(match.0) else { return nil }
            let isRange = text[..<match.range.lowerBound].contains(rangeStart) || text[match.range.upperBound...].contains(rangeEnd)
            let hasUnit = text[match.range.upperBound...].prefixMatch(of: unit) != nil
            let isLarge = value >= 100 && abs(value - year) > 1
            return Number(value: value, isHealthValue: !isRange && (isLarge || (hasUnit && value != 24)))
        }
    }

    // General advice such as "7 to 9 hours" is a range. Measurements are single values.
    private static var rangeStart: Regex<(Substring, Substring)> {
        /\d\s*(-|–|—|~|〜|to|bis|a|à|e|and|und|y|et|から|到|至|에서)\s*$/
    }
    private static var rangeEnd: Regex<(Substring, Substring)> {
        /^\s*(-|–|—|~|〜|to|bis|a|à|から|到|至|에서)\s*\d/
    }
    private static var unit: Regex<(Substring, Substring)> {
        /[\s*]*(h\b|hours?|hrs?|min|stunden?|heures?|horas?|or[ae]\b|時間|小时|小時|시간|분|分|km|mi\b|miles?|bpm|kcal|cal|kal)/
            .ignoresCase()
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
