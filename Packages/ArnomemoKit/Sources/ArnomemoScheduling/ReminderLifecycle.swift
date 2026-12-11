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

    /// Schedules the next occurrence, then stores the record.
    ///
    /// * If the reminder was already active, its previous event is cancelled
    ///   first, so re-activating (edit, reschedule) never leaves an orphan.
    /// * If storing fails, the new event is cancelled again (compensation).
    ///   Should that cancellation also fail, the event stays scheduled without
    ///   a record; the real scheduler must reconcile `scheduledEventIDs()`
    ///   against stored records at launch (see ARCHITECTURE.md, extension points).
    @discardableResult
    public func activate(_ reminder: Reminder) async throws(ReminderLifecycleError) -> ScheduledEventID {
        guard let fireDate = reminder.schedule.nextOccurrence(after: dateProvider.now, calendar: calendar) else {
            throw .noUpcomingOccurrence
        }

        if let previous = try await existingRecord(for: reminder.id)?.scheduledEventID {
            try await cancelIfScheduled(previous)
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
            try await cancelIfScheduled(eventID)
        }

        do {
            try await repository.delete(id)
        } catch {
            throw .persistence(error)
        }
    }

    // MARK: - Helpers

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
