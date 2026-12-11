import ArnomemoDomain
public enum PersistenceError: Error, Equatable, Sendable { case notFound(ReminderID), storageUnavailable(String), corrupted(String) }
public struct ReminderRecord: Hashable, Codable, Sendable { public let reminder: Reminder; public let scheduledEventID: ScheduledEventID?
    public init(reminder: Reminder, scheduledEventID: ScheduledEventID?) { self.reminder = reminder; self.scheduledEventID = scheduledEventID } }
public protocol ReminderRepository: Sendable {
    func save(_ record: ReminderRecord) async throws(PersistenceError)
    func record(for id: ReminderID) async throws(PersistenceError) -> ReminderRecord
    func allRecords() async throws(PersistenceError) -> [ReminderRecord]
    func delete(_ id: ReminderID) async throws(PersistenceError)
}
