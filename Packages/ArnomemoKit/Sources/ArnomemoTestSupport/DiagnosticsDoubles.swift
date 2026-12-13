import Foundation
import ArnomemoDiagnostics
import ArnomemoDomain

/// Logger that keeps events in memory so tests can inspect them.
public final class RecordingLogger: EventLogger, @unchecked Sendable {
    private let lock = NSLock()
    private var recorded: [LogEvent] = []

    public init() {}

    public func log(_ event: LogEvent) {
        lock.lock(); defer { lock.unlock() }
        recorded.append(event)
    }

    public var events: [LogEvent] {
        lock.lock(); defer { lock.unlock() }
        return recorded
    }

    /// Every name and metadata value, **unredacted**, joined — used to prove
    /// that sensitive text was never handed to the logger at all.
    public var allText: String {
        events.map { event in
            ([event.name] + event.metadata.keys.sorted().map { key -> String in
                switch event.metadata[key]! {
                case .public(let value), .private(let value): return "\(key)=\(value)"
                }
            }).joined(separator: " ")
        }.joined(separator: "\n")
    }
}

/// Deterministic UUIDs: 00000000-0000-0000-0000-000000000001, …0002, …
public final class SequentialIdentifierGenerator: IdentifierGenerator, @unchecked Sendable {
    private let lock = NSLock()
    private var counter: UInt64 = 0

    public init() {}

    public func makeUUID() -> UUID {
        lock.lock(); counter += 1; let value = counter; lock.unlock()
        let hex = String(value, radix: 16)
        let padded = String(repeating: "0", count: 12 - hex.count) + hex
        return UUID(uuidString: "00000000-0000-0000-0000-\(padded)")!
    }
}
