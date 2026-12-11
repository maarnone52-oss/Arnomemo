import ArnomemoDomain

public enum PersistenceModule {
    public static let descriptor = ModuleDescriptor(name: "Persistence", dependencies: ["Domain"])
}

/// What is stored for a reminder: the reminder itself plus the identifier of
/// the system event currently scheduled for it (if any).
public struct ReminderRecord: Hashable, Codable, Sendable {
    public let reminder: Reminder
    public let scheduledEventID: ScheduledEventID?

    public init(reminder: Reminder, scheduledEventID: ScheduledEventID?) {
        self.reminder = reminder
        self.scheduledEventID = scheduledEventID
    }
}

public enum PersistenceError: Error, Equatable, Sendable {
    case notFound(ReminderID)
    case storageUnavailable(String)
    case corrupted(String)
}

/// Stores reminder records on the device. The real implementation (M02+,
/// e.g. SwiftData or files in the app container) lives in the app's
/// Platform Integration layer and must pass `ReminderRepositoryContract`.
///
/// Contract: `save` inserts or replaces by reminder ID; `record(for:)` and
/// `delete` throw `.notFound` for unknown IDs.
public protocol ReminderRepository: Sendable {
    func save(_ record: ReminderRecord) async throws(PersistenceError)
    func record(for id: ReminderID) async throws(PersistenceError) -> ReminderRecord
    func allRecords() async throws(PersistenceError) -> [ReminderRecord]
    func delete(_ id: ReminderID) async throws(PersistenceError)
}
