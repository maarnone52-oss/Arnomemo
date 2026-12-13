import Foundation
import ArnomemoDomain
import ArnomemoPersistence
import ArnomemoScheduling

/// Thrown by a contract suite when an implementation breaks the contract.
public struct ContractViolation: Error, CustomStringConvertible, Sendable {
    public let description: String
    init(_ description: String) { self.description = description }
}

/// Runs `body` and captures its typed outcome.
func outcome<T, E: Error>(_ body: () async throws(E) -> T) async -> Result<T, E> {
    do { return .success(try await body()) } catch { return .failure(error) }
}

private func require(_ condition: Bool, _ message: @autoclosure () -> String) throws(ContractViolation) {
    if !condition { throw ContractViolation(message()) }
}

/// Behaviour every `ReminderRepository` must have. Reuse it for the real
/// on-device implementation when it arrives (M02+).
public enum ReminderRepositoryContract {
    public static func verify<R: ReminderRepository>(make: () -> R) async throws {
        let repository = make()
        let first = ReminderRecord(
            reminder: try Reminder(title: "First", schedule: .once(at: Date(timeIntervalSince1970: 2_000_000_000))),
            scheduledEventID: nil
        )

        try require(try await repository.allRecords().isEmpty, "a new repository must be empty")

        try await repository.save(first)
        do {
            try require(try await repository.record(for: first.reminder.id) == first, "a saved record must be returned unchanged")
        } catch let error as PersistenceError {
            throw ContractViolation("a saved record must be readable, got \(error)")
        }
        try require(try await repository.allRecords() == [first], "allRecords must list saved records")

        let updated = ReminderRecord(reminder: first.reminder, scheduledEventID: try ScheduledEventID("event-42"))
        try await repository.save(updated)
        try require(try await repository.allRecords() == [updated], "saving the same reminder ID must replace the record")

        try await repository.delete(first.reminder.id)
        try require(try await repository.allRecords().isEmpty, "delete must remove the record")

        let unknown = ReminderID()
        let read = await outcome { () async throws(PersistenceError) in try await repository.record(for: unknown) }
        guard case .failure(.notFound(unknown)) = read else {
            throw ContractViolation("reading an unknown ID must throw notFound, got \(read)")
        }
        let deletion = await outcome { () async throws(PersistenceError) in try await repository.delete(unknown) }
        guard case .failure(.notFound(unknown)) = deletion else {
            throw ContractViolation("deleting an unknown ID must throw notFound, got \(deletion)")
        }
    }
}

/// Behaviour every `ReminderScheduler` must have, with the scheduler's clock at `now`.
public enum ReminderSchedulerContract {
    public static func verify<S: ReminderScheduler>(now: Date, make: () -> S) async throws {
        let scheduler = make()
        let title = "Contract title Zq9"
        let reminder = try Reminder(title: title, schedule: .once(at: now.addingTimeInterval(60)))

        try require(try await scheduler.scheduledEventIDs().isEmpty, "a new scheduler must have no events")

        let a = try await scheduler.schedule(reminder, at: now.addingTimeInterval(60))
        let b = try await scheduler.schedule(reminder, at: now.addingTimeInterval(120))
        try require(a != b, "each scheduling must return a distinct event ID")
        try require(
            !a.rawValue.localizedCaseInsensitiveContains(title) && !a.rawValue.localizedCaseInsensitiveContains("Zq9"),
            "event IDs must never contain user text (they are logged as public)"
        )
        try require(try await scheduler.scheduledEventIDs() == [a, b], "scheduled events must be listed")

        let past = now.addingTimeInterval(-1)
        let pastResult = await outcome { () async throws(SchedulingError) in try await scheduler.schedule(reminder, at: past) }
        guard case .failure(.fireDateInPast(past)) = pastResult else {
            throw ContractViolation("scheduling in the past must throw fireDateInPast, got \(pastResult)")
        }

        try await scheduler.cancel(a)
        try require(try await scheduler.scheduledEventIDs() == [b], "cancel must remove only that event")

        let repeatCancel = await outcome { () async throws(SchedulingError) in try await scheduler.cancel(a) }
        guard case .failure(.unknownEvent(a)) = repeatCancel else {
            throw ContractViolation("cancelling an unknown event must throw unknownEvent, got \(repeatCancel)")
        }
    }
}
