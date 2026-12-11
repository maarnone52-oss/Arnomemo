import Foundation

/// Validation failures for domain values. Thrown by initialisers so an
/// invalid value can never exist.
public enum DomainValidationError: Error, Equatable, Sendable {
    case emptyTitle
    case titleTooLong(maximum: Int)
    case invalidTimeOfDay(hour: Int, minute: Int)
    case invalidTemplateID(String)
    case invalidEventID
    case emptyDisplayName
}
