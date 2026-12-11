import Foundation

/// Lightweight reference to a character, enough to show it in lists and to
/// request an animation. Texture data is owned by the Characters module.
public struct CharacterReference: Hashable, Codable, Sendable {
    public let id: CharacterID
    public let displayName: String

    public init(id: CharacterID, displayName: String) throws(DomainValidationError) {
        let trimmed = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw .emptyDisplayName }
        self.id = id
        self.displayName = trimmed
    }

    private enum CodingKeys: String, CodingKey { case id, displayName }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(id: c.decode(CharacterID.self, forKey: .id), displayName: c.decode(String.self, forKey: .displayName))
    }
}
