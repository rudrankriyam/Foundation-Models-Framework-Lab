import Foundation
import FoundationModelsKit
import Testing
@testable import FoundationLabCore

struct HealthDataQuerierDaysTests {
    @Test(arguments: [
        ("2026-06-10T10:00:00Z", "2026-06-10", "2026-06-09", "2026-06-04"),
        // Clocks went forward on March 29 and back on October 25, close to midnight local time.
        ("2026-03-29T22:30:00Z", "2026-03-30", "2026-03-29", "2026-03-24"),
        ("2026-10-26T22:30:00Z", "2026-10-26", "2026-10-25", "2026-10-20")
    ])
    func weekIsSevenDaysThatEndToday(now: String, today: String, yesterday: String, weekStart: String) throws {
        let days = FoundationModelsHealthDataQuerier.days(for: QueryHealthDataRequest(
            query: "How far did I walk this week?",
            referenceDate: try Date(now, strategy: .iso8601),
            timeZoneIdentifier: "Europe/Berlin",
            context: FoundationModelInvocationContext(source: .app)
        ))

        #expect(days.today == today)
        #expect(days.yesterday == yesterday)
        #expect(days.weekStart == weekStart)
    }
}
