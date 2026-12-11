import Foundation
import ArnomemoDomain
import ArnomemoPersistence
import ArnomemoScheduling
import ArnomemoTemplates
import ArnomemoCharacters
import ArnomemoAnimation

// Test doubles. Test-only code: never linked into the app target.

/// A clock frozen at a given instant, for deterministic tests.
public struct FixedDateProvider: DateProvider {
    public let now: Date
    public init(_ now: Date) { self.now = now }
}

/// In-memory `ReminderRepository` with failure injection.
public actor InMemoryReminderRepository: ReminderRepository {
    private var records: [ReminderID: ReminderRecord] = [:]
    private var nextSaveError: PersistenceError?

    public init() {}

    public func failNextSave(with error: PersistenceError) { nextSaveError = error }

    public func save(_ record: ReminderRecord) async throws(PersistenceError) {
        if let error = nextSaveError { nextSaveError = nil; throw error }
        records[record.reminder.id] = record
    }

    public func record(for id: ReminderID) async throws(PersistenceError) -> ReminderRecord {
        guard let record = records[id] else { throw .notFound(id) }
        return record
    }

    public func allRecords() async throws(PersistenceError) -> [ReminderRecord] {
        records.values.sorted { $0.reminder.id.rawValue.uuidString < $1.reminder.id.rawValue.uuidString }
    }

    public func delete(_ id: ReminderID) async throws(PersistenceError) {
        guard records.removeValue(forKey: id) != nil else { throw .notFound(id) }
    }
}

/// `ReminderScheduler` that records calls instead of creating system alarms.
/// Event IDs are sequential ("event-1", "event-2", …) for determinism.
public actor RecordingReminderScheduler: ReminderScheduler {
    private let dateProvider: any DateProvider
    private var counter = 0
    private var scheduled: [ScheduledEventID: Date] = [:]
    private var cancelled: [ScheduledEventID] = []
    private var nextScheduleError: SchedulingError?

    public init(dateProvider: any DateProvider) { self.dateProvider = dateProvider }

    public func failNextSchedule(with error: SchedulingError) { nextScheduleError = error }
    public func scheduledFireDates() -> [ScheduledEventID: Date] { scheduled }
    public func cancelledEventIDs() -> [ScheduledEventID] { cancelled }

    public func schedule(_ reminder: Reminder, at fireDate: Date) async throws(SchedulingError) -> ScheduledEventID {
        if let error = nextScheduleError { nextScheduleError = nil; throw error }
        guard fireDate > dateProvider.now else { throw .fireDateInPast(fireDate) }
        counter += 1
        let id: ScheduledEventID
        do { id = try ScheduledEventID("event-\(counter)") } catch { throw .systemFailure("invalid event id") }
        scheduled[id] = fireDate
        return id
    }

    public func cancel(_ eventID: ScheduledEventID) async throws(SchedulingError) {
        guard scheduled.removeValue(forKey: eventID) != nil else { throw .unknownEvent(eventID) }
        cancelled.append(eventID)
    }

    public func scheduledEventIDs() async throws(SchedulingError) -> Set<ScheduledEventID> {
        Set(scheduled.keys)
    }
}

/// Fixed list of templates.
public struct StubTemplateCatalog: TemplateCatalog {
    private let templates: [TemplateDescriptor]
    public init(templates: [TemplateDescriptor]) { self.templates = templates }

    public func allTemplates() async throws(TemplateCatalogError) -> [TemplateDescriptor] { templates }

    public func template(for id: TemplateID) async throws(TemplateCatalogError) -> TemplateDescriptor {
        guard let template = templates.first(where: { $0.id == id }) else { throw .notFound(id) }
        return template
    }
}

/// Fixed list of characters.
public struct StubCharacterLibrary: CharacterLibrary {
    private let characters: [CharacterReference]
    public init(characters: [CharacterReference]) { self.characters = characters }

    public func allCharacters() async throws(CharacterLibraryError) -> [CharacterReference] { characters }

    public func character(for id: CharacterID) async throws(CharacterLibraryError) -> CharacterReference {
        guard let character = characters.first(where: { $0.id == id }) else { throw .notFound(id) }
        return character
    }
}

/// `AnimationPlayer` that renders nothing and only drives the state machine.
public actor FakeAnimationPlayer: AnimationPlayer {
    private var machine = PlaybackStateMachine()
    public init() {}

    public var state: PlaybackState { machine.state }
    public func load(_ request: AnimationRequest) async throws(AnimationError) { try machine.load(request) }
    public func play() async throws(AnimationError) { try machine.play() }
    public func pause() async throws(AnimationError) { try machine.pause() }
    public func stop() async { machine.stop() }
}
