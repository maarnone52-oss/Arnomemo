import Foundation
import Testing
@testable import ArnomemoDiagnostics

@Suite("Logging")
struct LoggingTests {
    @Test("Log levels are ordered by severity")
    func levelOrdering() {
        #expect(LogLevel.debug < .info)
        #expect(LogLevel.info < .notice)
        #expect(LogLevel.notice < .error)
        #expect(LogLevel.error < .fault)
    }

    @Test("Private metadata is redacted, public metadata is shown, keys are sorted")
    func redaction() {
        let event = LogEvent(
            level: .info,
            category: .scheduling,
            name: "reminder.activated",
            metadata: ["title": .private("Call mum"), "id": .public("A1"), "code": .public("SCH-001")]
        )
        #expect(event.redactedDescription == "[info] scheduling reminder.activated code=SCH-001 id=A1 title=<private>")
        #expect(!event.redactedDescription.contains("Call mum"))
    }

    @Test("Events without metadata render name only")
    func noMetadata() {
        let event = LogEvent(level: .notice, category: .app, name: "app.launched")
        #expect(event.redactedDescription == "[notice] app app.launched")
    }

    @Test("Event names must be lowercase dotted words", arguments: [
        ("app.launched", true), ("reminder.activation_failed", true), ("a", true),
        ("", false), ("App.Launched", false), ("reminder activated", false), (".x", false), ("x.", false), ("a..b", false),
    ])
    func eventNames(name: String, valid: Bool) {
        #expect(LogEvent.isValidName(name) == valid)
    }

    @Test("Categories have stable raw values")
    func categories() {
        #expect(LogCategory.app.rawValue == "app")
        #expect(LogCategory.scheduling.rawValue == "scheduling")
        #expect(LogCategory.persistence.rawValue == "persistence")
        #expect(LogCategory.templates.rawValue == "templates")
        #expect(LogCategory.characters.rawValue == "characters")
        #expect(LogCategory.animation.rawValue == "animation")
    }

    @Test("NullLogger accepts events and does nothing")
    func nullLogger() {
        NullLogger().log(LogEvent(level: .fault, category: .app, name: "x"))
    }

    @Test("Diagnostics is a root module")
    func descriptor() {
        #expect(DiagnosticsModule.descriptor.name == "Diagnostics")
        #expect(DiagnosticsModule.descriptor.dependencies.isEmpty)
    }
}

@Suite("Error codes")
struct ErrorCodeTests {
    @Test("Codes render as ABC-001")
    func rendering() {
        #expect(ErrorCode(domain: "SCH", number: 2).description == "SCH-002")
        #expect(ErrorCode(domain: "PER", number: 120).description == "PER-120")
    }

    @Test("Well-formed codes have 3 uppercase letters and a number 1…999", arguments: [
        ("SCH", 1, true), ("ABC", 999, true), ("sch", 1, false), ("SC", 1, false), ("SCHX", 1, false),
        ("S1H", 1, false), ("SCH", 0, false), ("SCH", 1000, false),
    ])
    func wellFormed(domain: String, number: Int, expected: Bool) {
        #expect(ErrorCode(domain: domain, number: number).isWellFormed == expected)
    }
}
