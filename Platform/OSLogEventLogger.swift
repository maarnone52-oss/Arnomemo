import Foundation
import os
import ArnomemoDiagnostics

/// Writes `LogEvent`s to Apple's unified logging system (`os.Logger`).
///
/// Unified logs stay on the device: ARNOMEMO never reads them back, exports
/// them or sends them anywhere. Private metadata is logged with
/// `privacy: .private`, so the system redacts it outside a debugger.
struct OSLogEventLogger: EventLogger {
    private let subsystem: String

    init(subsystem: String = Bundle.main.bundleIdentifier ?? "it.arnone.arnomemo") {
        self.subsystem = subsystem
    }

    func log(_ event: LogEvent) {
        let logger = Logger(subsystem: subsystem, category: event.category.rawValue)
        let type = Self.osLogType(for: event.level)
        let name = event.name
        let publicPart = event.metadata.keys.sorted().compactMap { key -> String? in
            if case .public(let value) = event.metadata[key]! { return "\(key)=\(value)" }
            return nil
        }.joined(separator: " ")
        let privatePart = event.metadata.keys.sorted().compactMap { key -> String? in
            if case .private(let value) = event.metadata[key]! { return "\(key)=\(value)" }
            return nil
        }.joined(separator: " ")
        if privatePart.isEmpty {
            logger.log(level: type, "\(name, privacy: .public) \(publicPart, privacy: .public)")
        } else {
            logger.log(level: type, "\(name, privacy: .public) \(publicPart, privacy: .public) \(privatePart, privacy: .private)")
        }
    }

    static func osLogType(for level: LogLevel) -> OSLogType {
        switch level {
        case .debug: return .debug
        case .info: return .info
        case .notice: return .default
        case .error: return .error
        case .fault: return .fault
        }
    }
}
