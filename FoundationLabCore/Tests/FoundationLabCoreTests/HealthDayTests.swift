import Foundation
import Testing

struct HealthDayTests {
    /// Monday, March 30, 2026, in Berlin. Clocks went forward the day before.
    private let now = Date(timeIntervalSince1970: 1_774_857_600)
    private let timeZone = TimeZone(identifier: "Europe/Berlin") ?? .gmt

    @Test(arguments: [
        ("yesterday", "2026-03-29"),
        ("2026-03-28", "2026-03-28"),
        ("Friday", "2026-03-27"),
        ("last Monday", "2026-03-23"),
        ("March 20", "2026-03-20"),
        ("December 20", "2025-12-20")
    ])
    func findsPastDays(words: String, day: String) throws {
        let style = Date.ISO8601FormatStyle(timeZone: timeZone).year().month().day()

        #expect(HealthDay(words, now: now, timeZone: timeZone) == .past(try Date(day, strategy: style)))
    }

    @Test(arguments: [nil, "Today", "last night", "2026-03-30", "Monday"])
    func findsToday(words: String?) {
        #expect(HealthDay(words, now: now, timeZone: timeZone) == .today)
    }

    @Test(arguments: ["last month", "last week", "2026-04-01", "February 30"])
    func refusesPeriodsItCannotRead(words: String) {
        #expect(HealthDay(words, now: now, timeZone: timeZone) == .unreadable)
    }
}
