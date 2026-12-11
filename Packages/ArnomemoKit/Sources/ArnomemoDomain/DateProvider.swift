import Foundation

/// Source of "now". Inject it so time-dependent logic stays deterministic.
public protocol DateProvider: Sendable {
    var now: Date { get }
}

/// The real clock.
public struct SystemDateProvider: DateProvider {
    public init() {}
    public var now: Date { Date() }
}
