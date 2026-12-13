import Foundation
import Testing
import ArnomemoDomain
import ArnomemoPersistence
import ArnomemoScheduling
import ArnomemoTestSupport

/// Every `ReminderRepository` / `ReminderScheduler` implementation must pass the
/// shared contract suites. Today only the in-memory doubles exist; the real
/// on-device implementations (later milestones) will be added to these lists.
@Suite("Service contracts")
struct RepositoryAndSchedulerContractTests {

    @Test("InMemoryReminderRepository satisfies ReminderRepositoryContract")
    func repositoryContract() async throws {
        try await ReminderRepositoryContract.verify { InMemoryReminderRepository() }
    }

    @Test("RecordingReminderScheduler satisfies ReminderSchedulerContract")
    func schedulerContract() async throws {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        try await ReminderSchedulerContract.verify(now: now) {
            RecordingReminderScheduler(dateProvider: FixedDateProvider(now))
        }
    }

    @Test("Contract suite detects a scheduler that puts user text in event IDs")
    func contractCatchesLeakyScheduler() async {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        await #expect(throws: ContractViolation.self) {
            try await ReminderSchedulerContract.verify(now: now) { TitleLeakingScheduler() }
        }
    }

    @Test("Contract suite detects a repository that loses data")
    func contractCatchesBrokenRepository() async {
        await #expect(throws: ContractViolation.self) {
            try await ReminderRepositoryContract.verify { ForgetfulRepository() }
        }
    }
}

/// Deliberately broken implementation used to prove the contract has teeth.
private actor ForgetfulRepository: ReminderRepository {
    func save(_ record: ReminderRecord) async throws(PersistenceError) {}
    func record(for id: ReminderID) async throws(PersistenceError) -> ReminderRecord { throw .notFound(id) }
    func allRecords() async throws(PersistenceError) -> [ReminderRecord] { [] }
    func delete(_ id: ReminderID) async throws(PersistenceError) {}
}

/// Deliberately broken: builds event IDs from the reminder title.
private actor TitleLeakingScheduler: ReminderScheduler {
    private var ids: Set<ScheduledEventID> = []
    func schedule(_ reminder: Reminder, at fireDate: Date) async throws(SchedulingError) -> ScheduledEventID {
        let id: ScheduledEventID
        do { id = try ScheduledEventID("\(reminder.title)-\(ids.count)") } catch { throw .systemFailure("") }
        ids.insert(id)
        return id
    }
    func cancel(_ eventID: ScheduledEventID) async throws(SchedulingError) {
        guard ids.remove(eventID) != nil else { throw .unknownEvent(eventID) }
    }
    func scheduledEventIDs() async throws(SchedulingError) -> Set<ScheduledEventID> { ids }
}
