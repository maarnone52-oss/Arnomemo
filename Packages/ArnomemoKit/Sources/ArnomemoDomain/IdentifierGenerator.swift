import Foundation

/// Source of new UUIDs. Inject it where identifiers are created so tests can
/// use deterministic values.
public protocol IdentifierGenerator: Sendable {
    func makeUUID() -> UUID
}

/// Random UUIDs from the system (no network, no device identifiers).
public struct SystemIdentifierGenerator: IdentifierGenerator {
    public init() {}
    public func makeUUID() -> UUID { UUID() }
}

extension ReminderID {
    public init(using generator: some IdentifierGenerator) { self.init(generator.makeUUID()) }
}

extension CharacterID {
    public init(using generator: some IdentifierGenerator) { self.init(generator.makeUUID()) }
}
