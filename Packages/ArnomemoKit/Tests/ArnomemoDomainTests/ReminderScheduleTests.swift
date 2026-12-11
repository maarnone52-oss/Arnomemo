import Foundation
import Testing
@testable import ArnomemoDomain

@Suite("ReminderSchedule")
struct ReminderScheduleTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Rome")!
        return calendar
    }()

    private func date(_ y: Int, _ mo: Int, _ d: Int, _ h: Int, _ mi: Int) -> Date {
        calendar.date(from: DateComponents(year: y, month: mo, day: d, hour: h, minute: mi))!
    }

    @Test("Time of day validates its bounds")
    func timeOfDayBounds() throws {
        _ = try TimeOfDay(hour: 0, minute: 0)
        _ = try TimeOfDay(hour: 23, minute: 59)
        #expect(throws: DomainValidationError.invalidTimeOfDay(hour: 24, minute: 0)) { try TimeOfDay(hour: 24, minute: 0) }
        #expect(throws: DomainValidationError.invalidTimeOfDay(hour: 8, minute: 60)) { try TimeOfDay(hour: 8, minute: 60) }
        #expect(throws: DomainValidationError.invalidTimeOfDay(hour: -1, minute: 0)) { try TimeOfDay(hour: -1, minute: 0) }
    }

    @Test("One-off schedule in the future fires at its date")
    func onceFuture() {
        let now = date(2026, 12, 11, 18, 0)
        let fire = date(2026, 12, 24, 9, 0)
        #expect(ReminderSchedule.once(at: fire).nextOccurrence(after: now, calendar: calendar) == fire)
    }

    @Test("One-off schedule at or before now has no next occurrence")
    func oncePast() {
        let now = date(2026, 12, 11, 18, 0)
        #expect(ReminderSchedule.once(at: now).nextOccurrence(after: now, calendar: calendar) == nil)
        #expect(ReminderSchedule.once(at: date(2026, 1, 1, 0, 0)).nextOccurrence(after: now, calendar: calendar) == nil)
    }

    @Test("Daily schedule later today fires today")
    func dailyLaterToday() throws {
        let schedule = ReminderSchedule.daily(at: try TimeOfDay(hour: 20, minute: 30))
        #expect(schedule.nextOccurrence(after: date(2026, 12, 11, 18, 0), calendar: calendar) == date(2026, 12, 11, 20, 30))
    }

    @Test("Daily schedule already passed today fires tomorrow")
    func dailyTomorrow() throws {
        let schedule = ReminderSchedule.daily(at: try TimeOfDay(hour: 8, minute: 30))
        #expect(schedule.nextOccurrence(after: date(2026, 12, 11, 18, 0), calendar: calendar) == date(2026, 12, 12, 8, 30))
        #expect(schedule.nextOccurrence(after: date(2026, 12, 11, 8, 30), calendar: calendar) == date(2026, 12, 12, 8, 30))
    }

    @Test("Daily schedule keeps wall-clock time across the DST change")
    func dailyAcrossDST() throws {
        // Europe/Rome switches to summer time on 2027-03-28 at 02:00.
        let schedule = ReminderSchedule.daily(at: try TimeOfDay(hour: 8, minute: 30))
        let next = try #require(schedule.nextOccurrence(after: date(2027, 3, 27, 9, 0), calendar: calendar))
        let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: next)
        #expect(parts == DateComponents(year: 2027, month: 3, day: 28, hour: 8, minute: 30))
    }

    @Test("Stored schedule format uses labelled keys")
    func codableFormat() throws {
        let once = String(decoding: try JSONEncoder().encode(ReminderSchedule.once(at: Date(timeIntervalSince1970: 0))), as: UTF8.self)
        let daily = String(decoding: try JSONEncoder().encode(ReminderSchedule.daily(at: try TimeOfDay(hour: 7, minute: 0))), as: UTF8.self)
        #expect(once.contains("\"at\""))
        #expect(daily.contains("\"at\""))
        #expect(!once.contains("_0"))
        #expect(!daily.contains("_0"))
    }
}
