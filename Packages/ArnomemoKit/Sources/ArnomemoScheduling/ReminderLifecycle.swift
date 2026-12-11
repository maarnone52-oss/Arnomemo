import Foundation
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

    public init(
        repository: any ReminderRepository,
        scheduler: any ReminderScheduler,
        dateProvider: any DateProvider,
        calendar: Calendar
    ) {
        self.repository = repository
        self.scheduler = scheduler
        self.dateProvider = dateProvider
        self.calendar = calendar
    }

    /// Schedules the next occurrence, then stores the record. If storing fails
    /// the event is cancelled again, so no orphan alarm is left behind.
    @discardableResult
    public func activate(_ reminder: Reminder) async throws(ReminderLifecycleError) -> ScheduledEventID {
        guard let fireDate = reminder.schedule.nextOccurrence(after: dateProvider.now, calendar: calendar) else {
            throw .noUpcomingOccurrence
        }

        let eventID: ScheduledEventID
        do {
            eventID = try await scheduler.schedule(reminder, at: fireDate)
        } catch {
            throw .scheduling(error)
        }

        do {
            try await repository.save(ReminderRecord(reminder: reminder, scheduledEventID: eventID))
        } catch {
            try? await scheduler.cancel(eventID)
            throw .persistence(error)
        }
        return eventID
    }

    /// Cancels the scheduled event (if it still exists) and deletes the record.
    public func deactivate(_ id: ReminderID) async throws(ReminderLifecycleError) {
        let record: ReminderRecord
        do {
            record = try await repository.record(for: id)
        } catch {
            throw .persistence(error)
        }

        if let eventID = record.scheduledEventID {
            do {
                try await scheduler.cancel(eventID)
            } catch .unknownEvent {
                // Already gone (fired or removed by the system): nothing to cancel.
            } catch {
                throw .scheduling(error)
            }
        }

        do {
            try await repository.delete(id)
        } catch {
            throw .persistence(error)
        }
    }
}
