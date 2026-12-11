import Foundation
import Testing
@testable import ArnomemoDomain

@Suite("Reminder")
struct ReminderTests {
    private let schedule = ReminderSchedule.once(at: Date(timeIntervalSince1970: 1_800_000_000))

    @Test("Title is stored trimmed")
    func titleIsTrimmed() throws {
        let reminder = try Reminder(title: "  Water the plants \n", schedule: schedule)
        #expect(reminder.title == "Water the plants")
    }

    @Test("Blank titles are rejected", arguments: ["", "   ", "\n\t "])
    func blankTitleRejected(title: String) {
        #expect(throws: DomainValidationError.emptyTitle) {
            try Reminder(title: title, schedule: schedule)
        }
    }

    @Test("Titles longer than 120 characters are rejected")
    func longTitleRejected() throws {
        _ = try Reminder(title: String(repeating: "a", count: 120), schedule: schedule)
        #expect(throws: DomainValidationError.titleTooLong(maximum: 120)) {
            try Reminder(title: String(repeating: "a", count: 121), schedule: schedule)
        }
    }

    @Test("Optional character and template are kept")
    func keepsReferences() throws {
        let character = CharacterID()
        let template = try TemplateID("wave-hello")
        let reminder = try Reminder(title: "Call mum", schedule: schedule, character: character, template: template)
        #expect(reminder.character == character)
        #expect(reminder.template == template)
    }

    @Test("Reminder survives a Codable round trip")
    func codableRoundTrip() throws {
        let reminder = try Reminder(
            title: "Stretch",
            schedule: .daily(at: TimeOfDay(hour: 7, minute: 15)),
            character: CharacterID(),
            template: TemplateID("jump")
        )
        let data = try JSONEncoder().encode(reminder)
        #expect(try JSONDecoder().decode(Reminder.self, from: data) == reminder)
    }

    @Test("Decoding rejects an invalid stored title")
    func decodingValidates() throws {
        let valid = try Reminder(title: "Ok", schedule: schedule)
        var json = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(valid)) as? [String: Any])
        json["title"] = "   "
        let data = try JSONSerialization.data(withJSONObject: json)
        #expect(throws: (any Error).self) {
            try JSONDecoder().decode(Reminder.self, from: data)
        }
    }
}
