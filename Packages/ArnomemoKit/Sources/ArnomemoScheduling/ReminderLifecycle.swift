import Foundation
import ArnomemoDiagnostics
import ArnomemoDomain
import ArnomemoPersistence

public enum ReminderLifecycleError: Error, Equatable, Sendable {
    case noUpcomingOccurrence
    case scheduling(SchedulingError)
    case persistence(PersistenceError)
}

/// Keeps stored reminders and scheduled system events consistent.
/// All collaborators are injected, so tests use doubles and the app later
/// injects the real on-device implementations.
public struct ReminderLifecycle: Sendable {
    private let repository: any ReminderRepository
    private let scheduler: any ReminderScheduler
    private let dateProvider: any DateProvider
    private let calendar: Calendar
    private let logger: any EventLogger

    public init(
        repository: any ReminderRepository,
        scheduler: any ReminderScheduler,
        dateProvider: any DateProvider,
        calendar: Calendar,
        logger: any EventLogger = NullLogger()
    ) {
        self.repository = repository
        self.scheduler = scheduler
        self.dateProvider = dateProvider
        self.calendar = calendar
        self.logger = logger
    }

    /// Schedules the next occurrence, stores the record, and only then
    /// cancels the reminder's previous event (if it was already active).
    ///
    /// * If scheduling or storing fails, the previous event and record stay
    ///   untouched, so the user's working alarm is never lost.
    /// * If storing fails, the new event is cancelled again (compensation).
    ///   If that cancellation fails too, `reminder.compensation_failed` is
    ///   logged; the real scheduler must reconcile `scheduledEventIDs()`
    ///   against stored records at launch (see ARCHITECTURE.md).
    /// * If cancelling the previous event fails after a successful save,
    ///   `reminder.previous_cancel_failed` is logged; activation still succeeds.
    ///
    /// Logs `reminder.activated` or `reminder.activation_failed` (with the
    /// error code). Reminder titles are never logged.
    @discardableResult
    public func activate(_ reminder: Reminder) async throws(ReminderLifecycleError) -> ScheduledEventID {
        do {
            let eventID = try await performActivate(reminder)
            log(.info, "reminder.activated", reminder.id, ["event": .public(eventID.rawValue)])
            return eventID
        } catch {
            log(.error, "reminder.activation_failed", reminder.id, ["code": .public(error.code.description)])
            throw error
        }
    }

    private func performActivate(_ reminder: Reminder) async throws(ReminderLifecycleError) -> ScheduledEventID {
        guard let fireDate = reminder.schedule.nextOccurrence(after: dateProvider.now, calendar: calendar) else {
            throw .noUpcomingOccurrence
        }
        let previous = try await existingRecord(for: reminder.id)?.scheduledEventID

        let eventID: ScheduledEventID
        do {
            eventID = try await scheduler.schedule(reminder, at: fireDate)
        } catch {
            throw .scheduling(error)
        }

        do {
            try await repository.save(ReminderRecord(reminder: reminder, scheduledEventID: eventID))
        } catch {
            do {
                try await scheduler.cancel(eventID)
            } catch let cancelError {
                log(.error, "reminder.compensation_failed", reminder.id, [
                    "event": .public(eventID.rawValue), "code": .public(cancelError.code.description),
                ])
            }
            throw .persistence(error)
        }

        if let previous, previous != eventID {
            do {
                try await cancelIfScheduled(previous)
            } catch {
                log(.error, "reminder.previous_cancel_failed", reminder.id, [
                    "event": .public(previous.rawValue), "code": .public(error.code.description),
                ])
            }
        }
        return eventID
    }

    /// Cancels the scheduled event (if it still exists) and deletes the record.
    /// Logs `reminder.deactivated` or `reminder.deactivation_failed`.
    public func deactivate(_ id: ReminderID) async throws(ReminderLifecycleError) {
        do {
            try await performDeactivate(id)
            log(.info, "reminder.deactivated", id, [:])
        } catch {
            log(.error, "reminder.deactivation_failed", id, ["code": .public(error.code.description)])
            throw error
        }
    }

    private func performDeactivate(_ id: ReminderID) async throws(ReminderLifecycleError) {
        let record: ReminderRecord
        do {
            record = try await repository.record(for: id)
        } catch {
            throw .persistence(error)
        }

        if let eventID = record.scheduledEventID {
            try await cancelIfScheduled(eventID)
        }

        do {
            try await repository.delete(id)
        } catch {
            throw .persistence(error)
        }
    }

    // MARK: - Helpers

    private func log(_ level: LogLevel, _ name: String, _ id: ReminderID, _ extra: [String: LogValue]) {
        var metadata = extra
        metadata["reminder"] = .public(id.rawValue.uuidString)
        logger.log(LogEvent(level: level, category: .scheduling, name: name, metadata: metadata))
    }

    /// The stored record, or `nil` if the reminder was never activated.
    private func existingRecord(for id: ReminderID) async throws(ReminderLifecycleError) -> ReminderRecord? {
        do {
            return try await repository.record(for: id)
        } catch .notFound {
            return nil
        } catch {
            throw .persistence(error)
        }
    }

    /// Cancels an event; one that already vanished (fired or removed by the
    /// system) is not an error.
    private func cancelIfScheduled(_ eventID: ScheduledEventID) async throws(ReminderLifecycleError) {
        do {
            try await scheduler.cancel(eventID)
        } catch .unknownEvent {
            return
        } catch {
            throw .scheduling(error)
        }
    }
}

extension ReminderLifecycleError: CodedError {
    /// Wrapped errors keep the code of their cause.
    public var code: ErrorCode {
        switch self {
        case .noUpcomingOccurrence: return ErrorCode(domain: "LIF", number: 1)
        case .scheduling(let error): return error.code
        case .persistence(let error): return error.code
        }
    }
}
