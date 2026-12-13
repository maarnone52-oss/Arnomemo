import Foundation
import Testing
import ArnomemoDiagnostics
import ArnomemoDomain
import ArnomemoPersistence
import ArnomemoScheduling
import ArnomemoTemplates
import ArnomemoCharacters
import ArnomemoAnimation
import ArnomemoTestSupport

@Suite("Identifiers from generators")
struct IdentifierGenerationTests {
    @Test("Sequential generator is deterministic")
    func sequential() {
        let generator = SequentialIdentifierGenerator()
        #expect(generator.makeUUID().uuidString == "00000000-0000-0000-0000-000000000001")
        #expect(generator.makeUUID().uuidString == "00000000-0000-0000-0000-000000000002")
        #expect(SequentialIdentifierGenerator().makeUUID() == UUID(uuidString: "00000000-0000-0000-0000-000000000001"))
    }

    @Test("Sequential generator stays distinct under concurrent use")
    func concurrent() async {
        let generator = SequentialIdentifierGenerator()
        let ids = await withTaskGroup(of: UUID.self) { group in
            for _ in 0..<100 { group.addTask { generator.makeUUID() } }
            return await group.reduce(into: Set<UUID>()) { $0.insert($1) }
        }
        #expect(ids.count == 100)
    }

    @Test("Domain identifiers can be built from a generator")
    func domainIDs() {
        let generator = SequentialIdentifierGenerator()
        #expect(ReminderID(using: generator).rawValue.uuidString == "00000000-0000-0000-0000-000000000001")
        #expect(CharacterID(using: generator).rawValue.uuidString == "00000000-0000-0000-0000-000000000002")
    }

    @Test("System generator produces distinct values")
    func system() {
        let generator = SystemIdentifierGenerator()
        #expect(generator.makeUUID() != generator.makeUUID())
    }
}

@Suite("Error codes across modules")
struct ModuleErrorCodeTests {
    /// One value per case of every error enum in ArnomemoKit.
    /// When you add an error case, add it here and update the count in
    /// `unique()`; the exhaustive `code` switch already forces you to give it a code.
    static func allErrors() throws -> [any CodedError] {
        let reminderID = ReminderID()
        let eventID = try ScheduledEventID("e")
        let templateID = try TemplateID("t")
        let characterID = CharacterID()
        return [
            DomainValidationError.emptyTitle, DomainValidationError.titleTooLong(maximum: 1),
            DomainValidationError.invalidTimeOfDay(hour: 0, minute: 0), DomainValidationError.invalidTemplateID(""),
            DomainValidationError.invalidEventID, DomainValidationError.emptyDisplayName,
            PersistenceError.notFound(reminderID), PersistenceError.storageUnavailable(""), PersistenceError.corrupted(""),
            SchedulingError.permissionDenied, SchedulingError.fireDateInPast(Date()),
            SchedulingError.unknownEvent(eventID), SchedulingError.systemFailure(""),
            ReminderLifecycleError.noUpcomingOccurrence,
            TemplateValidationError.emptyName, TemplateValidationError.invalidFrameRate(0), TemplateValidationError.invalidFrameCount(0),
            TemplateCatalogError.notFound(templateID), TemplateCatalogError.unreadable(""),
            CharacterLibraryError.notFound(characterID), CharacterLibraryError.unreadable(""),
            AnimationError.nothingLoaded, AnimationError.invalidTransition(from: .idle, command: .play),
            AnimationError.frameOutOfRange(frame: 0, frameCount: 0),
        ]
    }

    @Test("Every error code is well-formed")
    func wellFormed() throws {
        for error in try Self.allErrors() {
            #expect(error.code.isWellFormed, "\(error) has malformed code \(error.code)")
        }
    }

    @Test("Every error case has its own code")
    func unique() throws {
        let codes = try Self.allErrors().map(\.code)
        #expect(Set(codes).count == codes.count)
        #expect(codes.count == 24)
    }

    @Test("Codes use the module prefixes")
    func prefixes() throws {
        #expect(DomainValidationError.emptyTitle.code.domain == "DOM")
        #expect(PersistenceError.corrupted("").code.domain == "PER")
        #expect(SchedulingError.permissionDenied.code.domain == "SCH")
        #expect(ReminderLifecycleError.noUpcomingOccurrence.code.domain == "LIF")
        #expect(TemplateValidationError.emptyName.code.domain == "TPL")
        #expect(TemplateCatalogError.unreadable("").code.domain == "TPL")
        #expect(CharacterLibraryError.unreadable("").code.domain == "CHR")
        #expect(AnimationError.nothingLoaded.code.domain == "ANI")
    }

    @Test("Lifecycle errors forward the wrapped code")
    func lifecycleForwards() {
        #expect(ReminderLifecycleError.scheduling(.permissionDenied).code == SchedulingError.permissionDenied.code)
        #expect(ReminderLifecycleError.persistence(.corrupted("x")).code == PersistenceError.corrupted("x").code)
    }
}

@Suite("Lifecycle logging")
struct LifecycleLoggingTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let title = "Secret birthday surprise"

    private func make(logger: RecordingLogger) -> (ReminderLifecycle, InMemoryReminderRepository, RecordingReminderScheduler) {
        let clock = FixedDateProvider(now)
        let repository = InMemoryReminderRepository()
        let scheduler = RecordingReminderScheduler(dateProvider: clock)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Rome")!
        let lifecycle = ReminderLifecycle(
            repository: repository, scheduler: scheduler, dateProvider: clock, calendar: calendar, logger: logger
        )
        return (lifecycle, repository, scheduler)
    }

    @Test("Activation logs the reminder ID but never the title")
    func activationLogged() async throws {
        let logger = RecordingLogger()
        let (lifecycle, _, _) = make(logger: logger)
        let reminder = try Reminder(title: title, schedule: .once(at: now.addingTimeInterval(60)))

        let eventID = try await lifecycle.activate(reminder)

        let events = logger.events
        #expect(events.map(\.name) == ["reminder.activated"])
        #expect(events.first?.level == .info)
        #expect(events.first?.category == .scheduling)
        #expect(events.first?.metadata["reminder"] == .public(reminder.id.rawValue.uuidString))
        #expect(events.first?.metadata["event"] == .public(eventID.rawValue))
        #expect(!logger.allText.contains(title))
    }

    @Test("A failed activation logs its error code")
    func activationFailureLogged() async throws {
        let logger = RecordingLogger()
        let (lifecycle, _, scheduler) = make(logger: logger)
        await scheduler.failNextSchedule(with: .permissionDenied)
        let reminder = try Reminder(title: title, schedule: .once(at: now.addingTimeInterval(60)))

        await #expect(throws: ReminderLifecycleError.scheduling(.permissionDenied)) {
            try await lifecycle.activate(reminder)
        }

        #expect(logger.events.map(\.name) == ["reminder.activation_failed"])
        #expect(logger.events.first?.level == .error)
        #expect(logger.events.first?.metadata["code"] == .public(SchedulingError.permissionDenied.code.description))
        #expect(!logger.allText.contains(title))
    }

    @Test("Deactivation success and failure are logged")
    func deactivationLogged() async throws {
        let logger = RecordingLogger()
        let (lifecycle, _, _) = make(logger: logger)
        let reminder = try Reminder(title: title, schedule: .once(at: now.addingTimeInterval(60)))
        try await lifecycle.activate(reminder)
        try await lifecycle.deactivate(reminder.id)
        await #expect(throws: ReminderLifecycleError.self) { try await lifecycle.deactivate(reminder.id) }

        #expect(logger.events.map(\.name) == ["reminder.activated", "reminder.deactivated", "reminder.deactivation_failed"])
        #expect(logger.events.allSatisfy { LogEvent.isValidName($0.name) })
        #expect(logger.events.last?.metadata["code"] == .public(PersistenceError.notFound(reminder.id).code.description))
        #expect(!logger.allText.contains(title))
    }

    @Test("A failed compensation is logged")
    func compensationFailureLogged() async throws {
        let logger = RecordingLogger()
        let clock = FixedDateProvider(now)
        let repository = InMemoryReminderRepository()
        let scheduler = CancelRefusingScheduler(base: RecordingReminderScheduler(dateProvider: clock))
        let lifecycle = ReminderLifecycle(
            repository: repository, scheduler: scheduler, dateProvider: clock,
            calendar: Calendar(identifier: .gregorian), logger: logger
        )
        await repository.failNextSave(with: .storageUnavailable("full"))

        await #expect(throws: ReminderLifecycleError.self) {
            try await lifecycle.activate(try Reminder(title: title, schedule: .once(at: now.addingTimeInterval(60))))
        }

        let names = logger.events.map(\.name)
        #expect(names == ["reminder.compensation_failed", "reminder.activation_failed"])
        #expect(logger.events.first?.metadata["code"] == .public(SchedulingError.systemFailure("").code.description))
        #expect(!logger.allText.contains(title))
    }

    @Test("Lifecycle without a logger still works (NullLogger default)")
    func defaultLogger() async throws {
        let clock = FixedDateProvider(now)
        let lifecycle = ReminderLifecycle(
            repository: InMemoryReminderRepository(),
            scheduler: RecordingReminderScheduler(dateProvider: clock),
            dateProvider: clock,
            calendar: Calendar(identifier: .gregorian)
        )
        try await lifecycle.activate(try Reminder(title: title, schedule: .once(at: now.addingTimeInterval(60))))
    }
}

/// Schedules normally but refuses every cancellation.
private actor CancelRefusingScheduler: ReminderScheduler {
    let base: RecordingReminderScheduler
    init(base: RecordingReminderScheduler) { self.base = base }
    func schedule(_ reminder: Reminder, at fireDate: Date) async throws(SchedulingError) -> ScheduledEventID {
        try await base.schedule(reminder, at: fireDate)
    }
    func cancel(_ eventID: ScheduledEventID) async throws(SchedulingError) { throw .systemFailure("refused") }
    func scheduledEventIDs() async throws(SchedulingError) -> Set<ScheduledEventID> { try await base.scheduledEventIDs() }
}
