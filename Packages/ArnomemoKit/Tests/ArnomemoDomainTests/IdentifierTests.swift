import Foundation
import Testing
@testable import ArnomemoDomain

@Suite("Identifiers")
struct IdentifierTests {
    @Test("Template IDs accept lowercase slugs", arguments: ["wave", "wave-hello", "jump-2", "a1-b2-c3"])
    func validTemplateIDs(raw: String) throws {
        #expect(try TemplateID(raw).rawValue == raw)
    }

    @Test("Template IDs reject non-slugs", arguments: ["", "Wave", "wave hello", "-wave", "wave-", "wave--hello", "ondé"])
    func invalidTemplateIDs(raw: String) {
        #expect(throws: DomainValidationError.invalidTemplateID(raw)) { try TemplateID(raw) }
    }

    @Test("Template IDs are at most 64 characters")
    func templateIDLength() throws {
        _ = try TemplateID(String(repeating: "a", count: 64))
        let tooLong = String(repeating: "a", count: 65)
        #expect(throws: DomainValidationError.invalidTemplateID(tooLong)) { try TemplateID(tooLong) }
    }

    @Test("Scheduled event IDs must not be blank")
    func eventIDs() throws {
        #expect(try ScheduledEventID("event-1").rawValue == "event-1")
        #expect(throws: DomainValidationError.invalidEventID) { try ScheduledEventID("  ") }
    }

    @Test("UUID-based identifiers are distinct and stable")
    func uuidIdentifiers() {
        let uuid = UUID()
        #expect(ReminderID(uuid) == ReminderID(uuid))
        #expect(ReminderID() != ReminderID())
        #expect(CharacterID(uuid).rawValue == uuid)
    }

    @Test("Character references require a display name")
    func characterReference() throws {
        let reference = try CharacterReference(id: CharacterID(), displayName: " Nonna ")
        #expect(reference.displayName == "Nonna")
        #expect(throws: DomainValidationError.emptyDisplayName) {
            try CharacterReference(id: CharacterID(), displayName: " ")
        }
    }

    @Test("Domain depends only on Diagnostics")
    func moduleDescriptor() {
        #expect(DomainModule.descriptor.name == "Domain")
        #expect(DomainModule.descriptor.dependencies == ["Diagnostics"])
    }
}
