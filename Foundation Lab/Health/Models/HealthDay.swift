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

    private static func date(_ words: String, today: Date, calendar: Calendar) -> Date? {
        if words == "yesterday" {
            return calendar.date(byAdding: .day, value: -1, to: today)
        }
        if words == "the day before yesterday" || words == "day before yesterday" {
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
