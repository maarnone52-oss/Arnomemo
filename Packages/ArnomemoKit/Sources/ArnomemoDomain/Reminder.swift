import Foundation

/// A reminder the user creates: what to say, when, and optionally which
/// character performs which animation template.
public struct Reminder: Hashable, Codable, Sendable {
    public static let maximumTitleLength = 120

    public let id: ReminderID
    public let title: String
    public let schedule: ReminderSchedule
    public let character: CharacterID?
    public let template: TemplateID?

    public init(
        id: ReminderID = ReminderID(),
        title: String,
        schedule: ReminderSchedule,
        character: CharacterID? = nil,
        template: TemplateID? = nil
    ) throws(DomainValidationError) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw .emptyTitle }
        guard trimmed.count <= Reminder.maximumTitleLength else { throw .titleTooLong(maximum: Reminder.maximumTitleLength) }
        self.id = id
        self.title = trimmed
        self.schedule = schedule
        self.character = character
        self.template = template
    }

    private enum CodingKeys: String, CodingKey { case id, title, schedule, character, template }

    /// Decoding re-runs validation so stored data cannot bypass the rules.
    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(
            id: c.decode(ReminderID.self, forKey: .id),
            title: c.decode(String.self, forKey: .title),
            schedule: c.decode(ReminderSchedule.self, forKey: .schedule),
            character: c.decodeIfPresent(CharacterID.self, forKey: .character),
            template: c.decodeIfPresent(TemplateID.self, forKey: .template)
        )
    }
}
