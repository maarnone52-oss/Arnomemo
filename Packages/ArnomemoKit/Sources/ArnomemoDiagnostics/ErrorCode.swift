import Foundation

/// Stable, user-safe identifier of an error cause, e.g. `SCH-002`.
/// Codes appear in logs (and later in support screens) instead of error
/// payloads, which may contain private data. Never reuse or renumber a code.
public struct ErrorCode: Hashable, Sendable, CustomStringConvertible {
    public let domain: String
    public let number: Int

    public init(domain: String, number: Int) {
        self.domain = domain
        self.number = number
    }

    /// Three uppercase ASCII letters and a number in 1…999.
    public var isWellFormed: Bool {
        domain.unicodeScalars.count == 3
            && domain.unicodeScalars.allSatisfy { ("A"..."Z").contains($0) }
            && (1...999).contains(number)
    }

    public var description: String {
        let digits = String(number)
        return "\(domain)-\(String(repeating: "0", count: max(0, 3 - digits.count)))\(digits)"
    }
}

/// An error that carries a stable `ErrorCode`.
public protocol CodedError: Error {
    var code: ErrorCode { get }
}
