import Foundation

/// Wall-clock time of day (local time zone of the supplied calendar).
public struct TimeOfDay: Hashable, Codable, Sendable {
    public let hour: Int
    public let minute: Int

    public init(hour: Int, minute: Int) throws(DomainValidationError) {
        guard (0...23).contains(hour), (0...59).contains(minute) else {
            throw .invalidTimeOfDay(hour: hour, minute: minute)
        }
        self.hour = hour
        self.minute = minute
    }

    private enum CodingKeys: String, CodingKey { case hour, minute }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(hour: c.decode(Int.self, forKey: .hour), minute: c.decode(Int.self, forKey: .minute))
    }
}

/// When a reminder fires. Deliberately minimal; more rules arrive with the
/// scheduling milestone. Associated values are labelled so the stored JSON
/// uses stable keys (`{"once":{"at":…}}`, `{"daily":{"at":…}}`).
public enum ReminderSchedule: Hashable, Codable, Sendable {
    case once(at: Date)
    case daily(at: TimeOfDay)

    /// The first fire date strictly after `date`, or `nil` if there is none.
    /// Pure and deterministic: time zone and DST come from `calendar`.
    public func nextOccurrence(after date: Date, calendar: Calendar) -> Date? {
        switch self {
        case .once(let fireDate):
            return fireDate > date ? fireDate : nil
        case .daily(let time):
            return calendar.nextDate(
                after: date,
                matching: DateComponents(hour: time.hour, minute: time.minute, second: 0),
                matchingPolicy: .nextTime,
                repeatedTimePolicy: .first,
                direction: .forward
            )
        }
    }
}
