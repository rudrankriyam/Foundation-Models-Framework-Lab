//
//  HealthDay.swift
//  FoundationLab
//

import Foundation

/// The day or period a Health question is about, read from the English words the model passes to the tool.
nonisolated enum HealthDay: Equatable {
    case today
    case past(Date)
    case lastSevenDays
    case unreadablePeriod
    case notUnderstood

    init(_ words: String?, now: Date = .now, timeZone: TimeZone = .current) {
        let words = (words ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "en_US")
        calendar.timeZone = timeZone
        let today = calendar.startOfDay(for: now)

        switch words {
        case "", "today", "now", "last night", "tonight", "this morning":
            self = .today
        case "this week", "weekly", "past week", "last 7 days", "last seven days", "past 7 days", "past seven days":
            self = .lastSevenDays
        default:
            guard let date = Self.date(words, today: today, calendar: calendar), date <= today else {
                let isPeriod = ["week", "month", "year", "days"].contains { words.contains($0) } && !words.hasSuffix("days ago")
                self = isPeriod ? .unreadablePeriod : .notUnderstood
                return
            }
            self = date == today ? .today : .past(date)
        }
    }

    /// A night belongs to the day it ends on. For last night's sleep, the model often passes "yesterday".
    init(night words: String?, now: Date = .now, timeZone: TimeZone = .current) {
        switch (words ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "yesterday":
            self = .today
        case let words where Self.dayBeforeYesterdayWords.contains(words):
            self.init("yesterday", now: now, timeZone: timeZone)
        default:
            self.init(words, now: now, timeZone: timeZone)
        }
    }

    /// Corrects the day the model passes when the person's own words name another one: exactly one weekday, the day before
    /// yesterday, or last week.
    static func words(_ words: String, askedIn question: String) -> String {
        let question = question.lowercased()
        let passed = words.lowercased()

        let namesLastWeek = lastWeekInQuestions.contains(where: question.contains)
        let weekdays = weekdaysInQuestions.filter { question.contains($0.pattern) }
        if weekdays.count == 1, !passed.contains(weekdays[0].name.lowercased()), !passed.contains(/\d/),
           !(namesLastWeek && passed == "last week"),
           ![average, thisWeek, since, fromWeekday, otherDay].contains(where: question.contains) {
            return weekdays[0].name
        }
        if HealthDay(passed) == .lastSevenDays {
            return namesLastWeek ? "last week" : words
        }
        guard passed == "yesterday" || passed == "last night" else { return words }
        let otherWords = dayBeforeYesterdayInQuestions.reduce(question) { $0.replacing($1, with: "") }
        let asksOnlyForDayBefore = otherWords != question && !otherWords.contains(yesterday)
        guard asksOnlyForDayBefore else { return words }
        return question.contains(night) ? "the night before last" : "the day before yesterday"
    }

    private static let dayBeforeYesterdayWords = [
        "the day before yesterday", "day before yesterday", "the night before last", "night before last"
    ]
    private static let dayBeforeYesterdayInQuestions = [
        "day before yesterday", "night before last", "vorgestern", "vorletzte nacht", "vorletzten nacht", "avant-hier",
        "avant hier", "anteayer", "antes de ayer", "anteanoche", "antes de anoche", "anteontem", "antes de ontem",
        "altro ieri", "altroieri", "ieri l'altro", "ieri l’altro", "一昨日", "おととい", "一昨夜", "前天", "그저께", "그제"
    ]
    private static var yesterday: Regex<Substring> {
        /yesterday|last night|gestern|letzte nacht|\bhier\b|\bayer\b|anoche|\bontem\b|\bieri\b|昨|어제/
    }

    private static var night: Regex<Substring> {
        /night|nacht|noche|noite|notte|soir|nuit|夜|晚|밤/
    }

    private static let lastWeekInQuestions = [
        "last week", "letzte woche", "letzten woche", "vorige woche", "semaine dernière", "semana pasada", "semana passada",
        "settimana scorsa", "先週", "上周", "上週", "上星期", "上个星期", "上個星期", "上礼拜", "上禮拜", "上个礼拜", "上個禮拜", "지난주"
    ]
    private static var average: Regex<Substring> {
        /average|schnitt|moyenne|\bmedia\b|média|平均|평균/
    }
    private static var thisWeek: Regex<Substring> {
        /this week|diese[rn]? woche|cette semaine|esta semana|questa settimana|今週|本[周週]|[这這]个?個?(?:星期|周|週|礼拜|禮拜)(?![一二三四五六日天])|이번 ?주/
    }
    private static var since: Regex<Substring> {
        /\b(?:since|seit|depuis|desde)\b|曜日?から|以[来來]|[从從][上这這]?[个個]?(?:星期|周|週|礼拜|禮拜)|부터/
    }
    private static var fromWeekday: Regex<Substring> {
        /\b(?:from (?:last )?(?:mon|tues|wednes|thurs|fri|satur|sun)day|ab \w+(?:tag|woch)\b|dal?(?:la)? (?:\w+dì\b|sabato|domenica))/
    }
    /// Words that name a second day or a range next to a weekday. "Freitag morgen" and "por la mañana" are the morning of a
    /// day, not tomorrow.
    private static var otherDay: Regex<Substring> {
        #/
        \b(?:today | yesterday | last\snight | this\s(?:morning | afternoon | evening) | tonight | tomorrow | between | until
        | weekend | heute | gestern | letzte\snacht | zwischen | bis | aujourd | hier | cette\snuit | nuit\sdernière
        | ce\s(?:matin | soir) | demain | entre | hoy | ayer | anoche | noche\spasada | esta\s(?:mañana | tarde | noche | manhã | noite)
        | oggi | ieri | stanotte | notte\sscorsa | stamattina | stasera | domani | hoje | ontem | noite\spassada | amanhã)\b
        | (?:^ | (?:[^gh] | ich)\s)morgen\b | (?:^ | [^a]\s)mañana\b
        | 今[日天朝夜晩晚早] | 昨 | 明[日天] | まで | [一二三四五六日天]到 | 오늘 | 어제 | 어젯밤 | 지난밤 | 간밤 | 내일 | 까지
        /#
    }
    private static var weekdaysInQuestions: [(name: String, pattern: Regex<Substring>)] {
        [
            ("Monday", /monday|montag|lundi|lunes|lunedì|segunda[- ](?:feira|passada)|na segunda(?![ \w])|月曜|[期周週拜]一(?!共|直|起)|월요일/),
            ("Tuesday", /tuesday|dienstag|mardi|martes|martedì|terça[- ](?:feira|passada)|na terça(?![ \w])|火曜|[期周週拜]二|화요일/),
            ("Wednesday", /wednesday|mittwoch|mercredi|miércoles|mercoledì|quarta[- ](?:feira|passada)|na quarta(?![ \w])|水曜|[期周週拜]三|수요일/),
            ("Thursday", /thursday|donnerstag|jeudi|jueves|giovedì|quinta[- ](?:feira|passada)|na quinta(?![ \w])|木曜|[期周週拜]四|목요일/),
            ("Friday", /friday|freitag|vendredi|viernes|venerdì|sexta[- ](?:feira|passada)|na sexta(?![ \w])|金曜|[期周週拜]五|금요일/),
            ("Saturday", /saturday|samstag|samedi|sábado|sabato|土曜|[期周週拜]六|토요일/),
            ("Sunday", /sunday|sonntag|dimanche|domingo|domenica|日曜|[期拜][日天]|(?:周|週)日(?!均)|일요일/)
        ]
    }

    private static func date(_ words: String, today: Date, calendar: Calendar) -> Date? {
        if words == "yesterday" {
            return calendar.date(byAdding: .day, value: -1, to: today)
        }
        if dayBeforeYesterdayWords.contains(words) {
            return calendar.date(byAdding: .day, value: -2, to: today)
        }
        if let date = try? Date(words, strategy: Date.ISO8601FormatStyle(timeZone: calendar.timeZone).year().month().day()) {
            return date
        }

        var parts = words.replacing(",", with: "").split(separator: " ").map(String.init).filter { $0 != "of" }
        let numbers = ["two", "three", "four", "five", "six", "seven"]
        if parts.count == 3, parts[1].hasPrefix("day"), parts[2] == "ago",
           let days = Int(parts[0]) ?? numbers.firstIndex(of: parts[0]).map({ $0 + 2 }), days >= 0 {
            return calendar.date(byAdding: .day, value: -days, to: today)
        }

        var components = DateComponents()
        if let name = parts.last, parts.count == 1 || parts == ["last", name],
           let weekday = calendar.weekdaySymbols.firstIndex(where: { $0.lowercased() == name }) {
            components.weekday = weekday + 1
        } else {
            if parts.count == 3, let year = Int(parts[2]), year > 999 {
                components.year = year
                parts.removeLast()
            }
            guard parts.count == 2,
                  let monthIndex = parts.firstIndex(where: { month($0, calendar: calendar) != nil }),
                  let day = Int(parts[1 - monthIndex].replacing(/(st|nd|rd|th)$/, with: "")) else {
                return nil
            }
            components.month = month(parts[monthIndex], calendar: calendar)
            components.day = day
        }

        let end = parts[0] == "last" ? today : calendar.date(byAdding: .day, value: 1, to: today)
        return end.flatMap {
            calendar.nextDate(after: $0, matching: components, matchingPolicy: .strict, direction: .backward)
        }
    }

    private static func month(_ name: String, calendar: Calendar) -> Int? {
        (calendar.monthSymbols.firstIndex { $0.lowercased() == name }
            ?? calendar.shortMonthSymbols.firstIndex { $0.lowercased() == name }).map { $0 + 1 }
    }
}
