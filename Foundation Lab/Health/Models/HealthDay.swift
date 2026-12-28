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
    case unreadable

    init(_ words: String?, now: Date = .now, timeZone: TimeZone = .current) {
        let words = (words ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "en_US")
        calendar.timeZone = timeZone
        let today = calendar.startOfDay(for: now)

        switch words {
        case "", "today", "now", "last night", "tonight", "this morning":
            self = .today
        case "this week", "weekly", "last 7 days", "past week":
            self = .lastSevenDays
        default:
            guard let date = Self.date(words, today: today, calendar: calendar), date <= today else {
                self = .unreadable
                return
            }
            self = date == today ? .today : .past(date)
        }
    }

    private static func date(_ words: String, today: Date, calendar: Calendar) -> Date? {
        if words == "yesterday" {
            return calendar.date(byAdding: .day, value: -1, to: today)
        }
        if let date = try? Date(words, strategy: Date.ISO8601FormatStyle(timeZone: calendar.timeZone).year().month().day()) {
            return date
        }

        let parts = words.split(separator: " ").map(String.init)
        var components = DateComponents()
        if let name = parts.last, parts.count == 1 || parts == ["last", name],
           let weekday = calendar.weekdaySymbols.firstIndex(where: { $0.lowercased() == name }) {
            components.weekday = weekday + 1
        } else if parts.count == 2, let day = Int(parts[1]),
                  let month = calendar.monthSymbols.firstIndex(where: { $0.lowercased() == parts[0] }) {
            components.month = month + 1
            components.day = day
        } else {
            return nil
        }

        let end = parts[0] == "last" ? today : calendar.date(byAdding: .day, value: 1, to: today)
        return end.flatMap {
            calendar.nextDate(after: $0, matching: components, matchingPolicy: .strict, direction: .backward)
        }
    }
}
