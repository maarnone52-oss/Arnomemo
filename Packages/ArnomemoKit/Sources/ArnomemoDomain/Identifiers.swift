import Foundation

/// Identifies a reminder. Owned by the domain; stable across launches.
public struct ReminderID: Hashable, Codable, Sendable {
    public let rawValue: UUID
    public init(_ rawValue: UUID = UUID()) { self.rawValue = rawValue }
}

/// Identifies a user-made character (photo texture + rig), M03+.
public struct CharacterID: Hashable, Codable, Sendable {
    public let rawValue: UUID
    public init(_ rawValue: UUID = UUID()) { self.rawValue = rawValue }
}

/// Identifies a bundled animation template by slug, e.g. "wave-hello".
public struct TemplateID: Hashable, Codable, Sendable {
    public static let maximumLength = 64
    public let rawValue: String

    public init(_ rawValue: String) throws(DomainValidationError) {
        guard TemplateID.isValidSlug(rawValue) else { throw .invalidTemplateID(rawValue) }
        self.rawValue = rawValue
    }

    public init(from decoder: any Decoder) throws {
        try self.init(try decoder.singleValueContainer().decode(String.self))
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }

    /// Lowercase ASCII letters and digits in groups separated by single hyphens.
    static func isValidSlug(_ value: String) -> Bool {
        guard !value.isEmpty, value.count <= maximumLength else { return false }
        let groups = value.split(separator: "-", omittingEmptySubsequences: false)
        return groups.allSatisfy { group in
            !group.isEmpty && group.unicodeScalars.allSatisfy { ("a"..."z").contains($0) || ("0"..."9").contains($0) }
        }
    }
}

/// Identifier the system scheduler assigned to a scheduled event (for
/// example a notification request identifier). Opaque to the domain, but it
/// must never be built from user content: it appears in logs as public.
public struct ScheduledEventID: Hashable, Codable, Sendable {
    public let rawValue: String

    public init(_ rawValue: String) throws(DomainValidationError) {
        guard !rawValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw .invalidEventID }
        self.rawValue = rawValue
    }

    public init(from decoder: any Decoder) throws {
        try self.init(try decoder.singleValueContainer().decode(String.self))
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}
