import Foundation

/// Severity, lowest to highest. Mirrors Apple's unified logging levels.
public enum LogLevel: Int, Comparable, Sendable, CaseIterable {
    case debug, info, notice, error, fault

    public static func < (lhs: LogLevel, rhs: LogLevel) -> Bool { lhs.rawValue < rhs.rawValue }

    var label: String {
        switch self {
        case .debug: return "debug"
        case .info: return "info"
        case .notice: return "notice"
        case .error: return "error"
        case .fault: return "fault"
        }
    }
}

/// Area of the app an event belongs to (becomes the os_log category).
public struct LogCategory: Hashable, Sendable {
    public let rawValue: String
    public init(_ rawValue: String) { self.rawValue = rawValue }

    public static let app = LogCategory("app")
    public static let scheduling = LogCategory("scheduling")
    public static let persistence = LogCategory("persistence")
    public static let templates = LogCategory("templates")
    public static let characters = LogCategory("characters")
    public static let animation = LogCategory("animation")
}

/// A metadata value with an explicit privacy choice. Anything that could
/// identify the user or contains user text must be `.private`.
public enum LogValue: Hashable, Sendable {
    case `public`(String)
    case `private`(String)

    var redacted: String {
        switch self {
        case .public(let value): return value
        case .private: return "<private>"
        }
    }
}

/// A structured, privacy-aware log event. `name` is a stable machine-readable
/// identifier such as `reminder.activated`; free-form messages are avoided so
/// user text cannot slip into logs by accident.
public struct LogEvent: Hashable, Sendable {
    public let level: LogLevel
    public let category: LogCategory
    public let name: String
    public let metadata: [String: LogValue]

    public init(level: LogLevel, category: LogCategory, name: String, metadata: [String: LogValue] = [:]) {
        assert(LogEvent.isValidName(name), "Invalid log event name: \(name)")
        self.level = level
        self.category = category
        self.name = name
        self.metadata = metadata
    }

    /// Lowercase ASCII words (letters, digits, `_`) separated by single dots.
    public static func isValidName(_ name: String) -> Bool {
        let parts = name.split(separator: ".", omittingEmptySubsequences: false)
        return !name.isEmpty && parts.allSatisfy { part in
            !part.isEmpty && part.unicodeScalars.allSatisfy {
                ("a"..."z").contains($0) || ("0"..."9").contains($0) || $0 == "_"
            }
        }
    }

    /// Text form with private values replaced by `<private>`; keys sorted so
    /// the output is deterministic.
    public var redactedDescription: String {
        let fields = metadata.keys.sorted().map { "\($0)=\(metadata[$0]!.redacted)" }
        return (["[\(level.label)]", category.rawValue, name] + fields).joined(separator: " ")
    }
}

/// Receives log events. Logging never throws and must never crash the caller.
/// The app's implementation writes to Apple's unified log, which stays on
/// the device; nothing is ever uploaded.
public protocol EventLogger: Sendable {
    func log(_ event: LogEvent)
}

/// Discards every event. The default where no logger is injected.
public struct NullLogger: EventLogger {
    public init() {}
    public func log(_ event: LogEvent) {}
}
