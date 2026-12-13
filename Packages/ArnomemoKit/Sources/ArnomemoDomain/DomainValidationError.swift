import Foundation
import ArnomemoDiagnostics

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

extension DomainValidationError: CodedError {
    public var code: ErrorCode {
        switch self {
        case .emptyTitle: return ErrorCode(domain: "DOM", number: 1)
        case .titleTooLong: return ErrorCode(domain: "DOM", number: 2)
        case .invalidTimeOfDay: return ErrorCode(domain: "DOM", number: 3)
        case .invalidTemplateID: return ErrorCode(domain: "DOM", number: 4)
        case .invalidEventID: return ErrorCode(domain: "DOM", number: 5)
        case .emptyDisplayName: return ErrorCode(domain: "DOM", number: 6)
        }
    }
}
