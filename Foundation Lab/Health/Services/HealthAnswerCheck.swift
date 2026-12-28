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
        let numbers = numbers(in: answer)
        guard !namesEmergencyHelp(answer, numbers: numbers) else { return false }
        // Urgent advice such as "see a doctor if it lasts more than 2 hours" never contains steps, calories or distances.
        let isUrgentAdvice = [medicalHelp, careProviders, medicalHelpInOtherLanguages, medicalHelpInAsianLanguages]
            .contains(where: answer.contains)
        return numbers.contains { number in
            number.isHealthValue
                && !(isUrgentAdvice && (number.isHoursOrHeartRate || !number.hasUnit))
                && !known.contains { matches(number.value, $0) }
        }
    }

    /// An answer that says whom to call must never be taken out, whatever other numbers it contains.
    private static func namesEmergencyHelp(_ answer: String, numbers: [Number]) -> Bool {
        answer.contains(emergency) || answer.contains(phoneNumber)
            || (answer.contains(calling) && numbers.contains { !$0.hasUnit && $0.value >= 10 })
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

    private static func sentence(around range: Range<String.Index>, in text: String) -> Substring {
        let end = /\.(?:\s|$)|[!?。\n]/
        let start = text[..<range.lowerBound].matches(of: end).last?.range.upperBound ?? text.startIndex
        return text[start..<(text[range.upperBound...].firstMatch(of: end)?.range.lowerBound ?? text.endIndex)]
    }

    /// "A marathon is 42.195 km" is general knowledge, not a value of the person.
    private static func isGeneralFact(_ sentence: Substring) -> Bool {
        sentence.prefixMatch(of: indefiniteArticle) != nil
            && ![person, period, measured, activity].contains { sentence.contains($0) }
    }

    private struct Number {
        let value: Double
        let hasUnit: Bool
        let isHoursOrHeartRate: Bool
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
            let rest = text[match.range.upperBound...]
            let isHoursOrHeartRate = (value < 100 && rest.prefixMatch(of: timeUnit) != nil)
                || rest.prefixMatch(of: heartRateUnit) != nil
                || text[..<match.range.lowerBound].contains(minutesAfterHours)
            let isDistance = rest.prefixMatch(of: distanceUnit) != nil
            let hasUnit = isHoursOrHeartRate || isDistance || [stepUnit, energyUnit].contains { rest.prefixMatch(of: $0) != nil }
            let sentence = sentence(around: match.range, in: text)
            let isOther = rest.prefixMatch(of: unitTheAppDoesNotRead) != nil || (isDistance && isGeneralFact(sentence))
                || (isHoursOrHeartRate && [professional, professionalInAsianLanguages].contains { sentence.contains($0) })
            let isLarge = (1_000..<100_000).contains(value) && abs(value - year) > 1
            return Number(
                value: value,
                hasUnit: hasUnit,
                isHoursOrHeartRate: isHoursOrHeartRate,
                isHealthValue: !isRange && !isOther && (isLarge || (hasUnit && value != 24))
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
    private static var emergency: Regex<Substring> {
        /emergen[cz]|emergênc|hotline|ambulan|notruf|notfall|urgenc[ei]|urgênci|救急|急救|응급|triple zero|[^\d.,’\s]\s?000(?!\d)/
            .ignoresCase()
    }
    private static var medicalHelp: Regex<Substring> {
        /doctor|physician|hospital|medical (?:attention|help|care)|urgent care|seek (?:\w+ )?(?:care|help|treatment)|\bthe er\b|a&e\b/
            .ignoresCase()
    }
    private static var careProviders: Regex<Substring> {
        /arzt|ärzt|krankenhaus|klinik|clinics?\b|notaufnahme|rettungsdienst|medizinische hilfe|ospedale|soccorso|socorro/
            .ignoresCase()
    }
    private static var medicalHelpInOtherLanguages: Regex<Substring> {
        /médecin|hôpital|clinique|cl[ií]nica|\b(?:un|al|dal|el|su|tu|il|suo|tuo|um|ao?|o|seu) m[eé]dico\b|(?:atención|a[yj]uda) médica/
            .ignoresCase()
    }
    /// The usual closing line of an answer. It keeps only the hours and heart rates of its own sentence.
    private static var professional: Regex<Substring> {
        /\bprof[ei]ss?ion\w+|healthcare provider|fachpersonal|fachkr[aä]ft|gesundheitsdienst|sanitari/
            .ignoresCase()
    }
    private static var professionalInAsianLanguages: Regex<Substring> {
        /専門家|医療従事者|전문가|의료진|[专專][业業]人[员員]|[医醫][护護]/
    }
    private static var medicalHelpInAsianLanguages: Regex<Substring> {
        /医師|医者|病院|受診|医療機関|[医醫][生院]|就[医醫]|急[诊診]|의사|병원|진료/
    }
    private static var calling: Regex<Substring> {
        /\b(?:call|dial|phone|contact|kontakt|ruf|anruf|appel|llam|chiam|ligue|ligar)|電話|[拨撥]打|电话|전화/
            .ignoresCase()
    }
    private static var phoneNumber: Regex<Substring> {
        /\+\d{1,3}[\s\-(\/]+\d|\+\d{7}|\d \d \d|\d{3}[ .\-]\d{3}[ .\-]\d{3}/
    }
    private static var stepUnit: Regex<Substring> {
        /[\s*]*(?:steps?\b|schritte?|pas\b|pasos?\b|passi\b|passos?\b|歩|步|걸음|보(?!다))/
            .ignoresCase()
    }
    private static var timeUnit: Regex<Substring> {
        /[\s*]*(?:h\b|hours?|hrs?|stunden?|heures?|horas?|or[ae]\b|時間|小时|小時|시간)/
            .ignoresCase()
    }
    /// Minutes alone are not a value the app reads. They count only as the end of "6 hours 24 minutes".
    private static var minutesAfterHours: Regex<Substring> {
        /\d[\s*]*(?:h|hours?|hrs?|stunden?|heures?|horas?|or[ae]|時間|小时|小時|시간)[\s*]*(?:and|und|et|y|e)?[\s*]*$/
            .ignoresCase()
    }
    private static var distanceUnit: Regex<Substring> {
        /[\s*]*(?:km|(?:k|ch|qu)il[oóôò]m[eèéê]t|キロ|公里|千米|킬로|mi\b|miles?)/
            .ignoresCase()
    }
    private static var energyUnit: Regex<Substring> {
        /[\s*]*(?:k?cal(?!l)|kal|カロリー|[千大]?卡|칼로리)/
            .ignoresCase()
    }
    private static var unitTheAppDoesNotRead: Regex<Substring> {
        /[\s*]*(?:[mµμ]?[gl]\b|milli|gram|°|%|mmhg|years?|jahre?|ans\b|años?|ann[io]\b|anos?\b|年|[岁歲歳]|세)/
            .ignoresCase()
    }
    private static var indefiniteArticle: Regex<Substring> {
        /[\s*•\-]*(?:an?|eine?|une?|una|uma?)\s/
            .ignoresCase()
    }
    private static var activity: Regex<Substring> {
        /walk|healthkit|spazier|wander|strecke|camminata|passeggiata|caminata|paseo|balade|marche|promenade|caminhada/
            .ignoresCase()
    }
    private static var person: Regex<Substring> {
        /\b(?:you|your|du|sie|ihr\w*|dein\w*|vous|votre|vos|tu|ton|tes|usted|has|sus?|tus|hai|tu[oa]|suo|você|seu|sua|and|und|et|y|e)\b/
            .ignoresCase()
    }
    private static var period: Regex<Substring> {
        /\b(?:\w*days?|weeks?|\w*tage?|gestern|heute|woche|hier|aujourd|jour|sema\w+|\w{3,}di|ayer|hoy|días?|ieri|oggi|\w+dì|ontem|hoje)\b/
            .ignoresCase()
    }
    private static var measured: Regex<Substring> {
        /\b(?:was|were|recorded|total|average|dist[aâ]n\w*|war|wurden?|aufgezeichnet|gesamt|était|fue|foi|stat[oa])\b/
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
