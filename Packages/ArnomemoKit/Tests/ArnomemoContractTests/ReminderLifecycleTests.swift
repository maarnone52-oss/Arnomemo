import Foundation
import Testing
import ArnomemoDomain
import ArnomemoPersistence
import ArnomemoScheduling
import ArnomemoTestSupport

@Suite("ReminderLifecycle")
struct ReminderLifecycleTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Rome")!
        return calendar
    }()

    private func makeLifecycle(
        repository: InMemoryReminderRepository = InMemoryReminderRepository(),
        scheduler: RecordingReminderScheduler? = nil
    ) -> (ReminderLifecycle, InMemoryReminderRepository, RecordingReminderScheduler) {
        let clock = FixedDateProvider(now)
        let scheduler = scheduler ?? RecordingReminderScheduler(dateProvider: clock)
        let lifecycle = ReminderLifecycle(repository: repository, scheduler: scheduler, dateProvider: clock, calendar: calendar)
        return (lifecycle, repository, scheduler)
    }

    private func futureReminder() throws -> Reminder {
        try Reminder(title: "Take a break", schedule: .once(at: now.addingTimeInterval(3_600)))
    }

    @Test("Activating schedules the next occurrence and stores the event ID")
    func activateHappyPath() async throws {
        let (lifecycle, repository, scheduler) = makeLifecycle()
        let reminder = try futureReminder()

        let eventID = try await lifecycle.activate(reminder)

        #expect(await scheduler.scheduledFireDates() == [eventID: now.addingTimeInterval(3_600)])
        let stored = try await repository.record(for: reminder.id)
        #expect(stored == ReminderRecord(reminder: reminder, scheduledEventID: eventID))
    }

    @Test("Activating a reminder with no upcoming occurrence fails and stores nothing")
    func activateWithoutOccurrence() async throws {
        let (lifecycle, repository, scheduler) = makeLifecycle()
        let reminder = try Reminder(title: "Old", schedule: .once(at: now.addingTimeInterval(-60)))

        await #expect(throws: ReminderLifecycleError.noUpcomingOccurrence) {
            try await lifecycle.activate(reminder)
        }
        #expect(try await repository.allRecords().isEmpty)
        #expect(try await scheduler.scheduledEventIDs().isEmpty)
    }

    @Test("A scheduler failure is reported and nothing is stored")
    func schedulerFailure() async throws {
        let (lifecycle, repository, scheduler) = makeLifecycle()
        await scheduler.failNextSchedule(with: .permissionDenied)

        await #expect(throws: ReminderLifecycleError.scheduling(.permissionDenied)) {
            try await lifecycle.activate(try futureReminder())
        }
        #expect(try await repository.allRecords().isEmpty)
    }

    @Test("If saving fails after scheduling, the scheduled event is cancelled")
    func saveFailureCompensates() async throws {
        let (lifecycle, repository, scheduler) = makeLifecycle()
        await repository.failNextSave(with: .storageUnavailable("disk full"))

        await #expect(throws: ReminderLifecycleError.persistence(.storageUnavailable("disk full"))) {
            try await lifecycle.activate(try futureReminder())
        }
        #expect(try await scheduler.scheduledEventIDs().isEmpty)
        #expect(await scheduler.cancelledEventIDs().count == 1)
    }

    @Test("Re-activating a reminder cancels its previous event")
    func reactivateCancelsPrevious() async throws {
        let (lifecycle, repository, scheduler) = makeLifecycle()
        let reminder = try futureReminder()
        let first = try await lifecycle.activate(reminder)

        let second = try await lifecycle.activate(reminder)

        #expect(first != second)
        #expect(try await scheduler.scheduledEventIDs() == [second])
        #expect(await scheduler.cancelledEventIDs() == [first])
        #expect(try await repository.record(for: reminder.id).scheduledEventID == second)
    }

    @Test("Re-activating succeeds when the previous event already vanished")
    func reactivateAfterVanished() async throws {
        let (lifecycle, _, scheduler) = makeLifecycle()
        let reminder = try futureReminder()
        let first = try await lifecycle.activate(reminder)
        try await scheduler.cancel(first)

        let second = try await lifecycle.activate(reminder)

        #expect(try await scheduler.scheduledEventIDs() == [second])
    }

    @Test("If re-scheduling fails, the previous event keeps working")
    func reactivateSchedulingFailureKeepsOldEvent() async throws {
        let (lifecycle, repository, scheduler) = makeLifecycle()
        let reminder = try futureReminder()
        let first = try await lifecycle.activate(reminder)
        await scheduler.failNextSchedule(with: .systemFailure("busy"))

        await #expect(throws: ReminderLifecycleError.scheduling(.systemFailure("busy"))) {
            try await lifecycle.activate(reminder)
        }

        #expect(try await scheduler.scheduledEventIDs() == [first])
        #expect(try await repository.record(for: reminder.id).scheduledEventID == first)
    }

    @Test("If saving the re-activation fails, the previous event keeps working")
    func reactivateSaveFailureKeepsOldEvent() async throws {
        let (lifecycle, repository, scheduler) = makeLifecycle()
        let reminder = try futureReminder()
        let first = try await lifecycle.activate(reminder)
        await repository.failNextSave(with: .storageUnavailable("full"))

        await #expect(throws: ReminderLifecycleError.persistence(.storageUnavailable("full"))) {
            try await lifecycle.activate(reminder)
        }

        #expect(try await scheduler.scheduledEventIDs() == [first])
        #expect(try await repository.record(for: reminder.id).scheduledEventID == first)
    }

    @Test("Deactivating cancels the event and deletes the record")
    func deactivate() async throws {
        let (lifecycle, repository, scheduler) = makeLifecycle()
        let reminder = try futureReminder()
        let eventID = try await lifecycle.activate(reminder)

        try await lifecycle.deactivate(reminder.id)

        #expect(await scheduler.cancelledEventIDs() == [eventID])
        #expect(try await repository.allRecords().isEmpty)
    }

    @Test("Deactivating still deletes the record when the system event already vanished")
    func deactivateVanishedEvent() async throws {
        let (lifecycle, repository, scheduler) = makeLifecycle()
        let reminder = try futureReminder()
        let eventID = try await lifecycle.activate(reminder)
        try await scheduler.cancel(eventID) // the system dropped it on its own

        try await lifecycle.deactivate(reminder.id)

        #expect(try await repository.allRecords().isEmpty)
    }

    @Test("Deactivating an unknown reminder reports notFound")
    func deactivateUnknown() async throws {
        let (lifecycle, _, _) = makeLifecycle()
        let id = ReminderID()
        await #expect(throws: ReminderLifecycleError.persistence(.notFound(id))) {
            try await lifecycle.deactivate(id)
        }
    }
}
