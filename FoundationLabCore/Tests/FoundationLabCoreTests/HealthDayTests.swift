import Foundation
import Testing

struct HealthDayTests {
    /// Monday, March 30, 2026, in Berlin. Clocks went forward the day before.
    private let now = Date(timeIntervalSince1970: 1_774_857_600)
    private let timeZone = TimeZone(identifier: "Europe/Berlin") ?? .gmt

    @Test(arguments: [
        ("yesterday", "2026-03-29"),
        ("the day before yesterday", "2026-03-28"),
        ("the night before last", "2026-03-28"),
        ("2 days ago", "2026-03-28"),
        ("seven days ago", "2026-03-23"),
        ("2026-03-28", "2026-03-28"),
        ("Friday", "2026-03-27"),
        ("last Monday", "2026-03-23"),
        ("March 20", "2026-03-20"),
        ("December 20", "2025-12-20"),
        ("December 20th", "2025-12-20"),
        ("Dec 20", "2025-12-20"),
        ("20 December", "2025-12-20"),
        ("20th of December", "2025-12-20"),
        ("December 20, 2024", "2024-12-20")
    ])
    func findsPastDays(words: String, day: String) throws {
        let style = Date.ISO8601FormatStyle(timeZone: timeZone).year().month().day()

        #expect(HealthDay(words, now: now, timeZone: timeZone) == .past(try Date(day, strategy: style)))
    }

    @Test(arguments: [nil, "Today", "last night", "2026-03-30", "Monday"])
    func findsToday(words: String?) {
        #expect(HealthDay(words, now: now, timeZone: timeZone) == .today)
    }

    @Test
    func readsANightByTheDayItEndsOn() {
        #expect(HealthDay(night: "yesterday", now: now, timeZone: timeZone) == .today)
        #expect(
            HealthDay(night: "The night before last", now: now, timeZone: timeZone)
                == HealthDay("yesterday", now: now, timeZone: timeZone)
        )
    }

    @Test(arguments: [
        ("Quantos passos eu dei anteontem?", "the day before yesterday"),
        ("Wie viele Schritte waren es vorgestern?", "the day before yesterday"),
        ("一昨日は何歩歩きましたか？", "the day before yesterday"),
        ("¿Cuánto dormí antes de anoche?", "the night before last"),
        ("Wie lange habe ich in der vorletzten Nacht geschlafen?", "the night before last"),
        ("How long did I sleep the night before last?", "the night before last"),
        ("Combien de pas ai-je faits avant hier ?", "the day before yesterday"),
        ("Quantos passos eu dei antes de ontem?", "the day before yesterday"),
        ("Quanti passi ho fatto l'altroieri?", "the day before yesterday"),
        ("How many steps yesterday and the day before yesterday?", "yesterday"),
        ("Combien de pas ai-je faits hier ?", "yesterday")
    ])
    func checksYesterdayAgainstTheQuestion(question: String, day: String) {
        #expect(HealthDay.words("yesterday", askedIn: question) == day)
    }

    @Test(arguments: [
        ("我禮拜三走了多少步？", "Tuesday", "Wednesday"),
        ("我禮拜五走了多少步？", "last week", "Friday"),
        ("How many steps on Friday?", "last Friday", "last Friday"),
        ("Did I reach 10,000 steps on Friday?", "this week", "Friday"),
        ("Did I walk more on Friday than today?", "today", "today"),
        ("How many steps between Monday and Friday?", "Monday", "Monday"),
        ("Steps on Friday, December 18?", "December 18", "December 18"),
        ("How many steps last week on Friday?", "last week", "last week"),
        ("How did I sleep last night? I have a race on Sunday.", "last night", "last night"),
        ("How many steps did I take today? On Friday I'm running.", "today", "today"),
        ("Wie habe ich letzte Nacht geschlafen? Am Sonntag laufe ich.", "last night", "last night"),
        ("Laufe ich morgen oder am Freitag?", "today", "today"),
        ("Wie viele Schritte bin ich Freitag morgen gegangen?", "Thursday", "Friday"),
        ("Comment ai-je dormi cette nuit ? Dimanche, je cours.", "last night", "last night"),
        ("¿Cuánto dormí anoche? El domingo corro.", "last night", "last night"),
        ("¿Cuántos pasos di el viernes por la mañana?", "Thursday", "Friday"),
        ("Come ho dormito stanotte? Domenica corro.", "last night", "last night"),
        ("Quantos passos dei esta manhã? No domingo eu corro.", "today", "today"),
        ("昨夜は何時間寝ましたか？日曜日にレースがあります。", "last night", "last night"),
        ("我今早走了多少步？星期天我要跑步。", "today", "today"),
        ("어젯밤 몇 시간 잤나요? 일요일에 달리기가 있어요.", "last night", "last night")
    ])
    func usesTheOnlyWeekdayInTheQuestion(question: String, passed: String, day: String) {
        #expect(HealthDay.words(passed, askedIn: question) == day)
    }

    @Test
    func checksLastNightAgainstTheQuestion() {
        #expect(HealthDay.words("last night", askedIn: "Sleep the night before last?") == "the night before last")
        #expect(HealthDay.words("last night", askedIn: "Last night and the night before last?") == "last night")
    }

    @Test(arguments: [
        ("我星期五走了多少步？", "Friday"),
        ("Quantos passos eu dei na sexta-feira?", "Friday"),
        ("我禮拜五走了多少步？", "Friday"),
        ("我礼拜三走了多少步？", "Wednesday"),
        ("我这周一共走了多少步？", "this week"),
        ("我这礼拜一共走了多少步？", "this week"),
        ("How many steps this week, including Friday?", "this week"),
        ("Wie viele Schritte seit Montag?", "this week"),
        ("Quantos passos eu dei na segunda semana?", "this week"),
        ("Quanti passi ho fatto da lunedì?", "this week"),
        ("金曜日から何歩歩きましたか？", "this week"),
        ("Quanti passi ho fatto venerdì da solo?", "Friday"),
        ("Quantos passos eu dei na sexta passada?", "Friday"),
        ("Quantos passos eu dei na sexta feira?", "Friday"),
        ("Quantos passos eu dei segunda passada?", "Monday"),
        ("Wie viele Schritte bin ich letzte Woche gegangen?", "last week"),
        ("How many steps in the last 7 days?", "this week"),
        ("How does Friday compare with my average this week?", "this week")
    ])
    func checksTheWeekAgainstTheQuestion(question: String, day: String) {
        #expect(HealthDay.words("this week", askedIn: question) == day)
    }

    @Test(arguments: ["this week", "past 7 days", "last seven days"])
    func findsTheWeek(words: String) {
        #expect(HealthDay(words, now: now, timeZone: timeZone) == .lastSevenDays)
    }

    @Test(arguments: ["last month", "last week", "last 30 days"])
    func refusesPeriodsItCannotRead(words: String) {
        #expect(HealthDay(words, now: now, timeZone: timeZone) == .unreadablePeriod)
    }

    @Test(arguments: ["2026-04-01", "February 30", "12/11", "the 20th", "December 20, 2026", "-3 days ago"])
    func refusesDaysItDoesNotUnderstand(words: String) {
        #expect(HealthDay(words, now: now, timeZone: timeZone) == .notUnderstood)
    }
}
