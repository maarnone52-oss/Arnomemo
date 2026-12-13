import Foundation
import ArnomemoDiagnostics
import ArnomemoDomain

public enum SchedulingModule {
    public static let descriptor = ModuleDescriptor(name: "Scheduling", dependencies: ["Diagnostics", "Domain", "Persistence"])
}

public enum SchedulingError: Error, Equatable, Sendable {
    case permissionDenied
    case fireDateInPast(Date)
    case unknownEvent(ScheduledEventID)
    case systemFailure(String)
}

/// Creates and cancels on-device events that fire a reminder. The real
/// implementation (later milestone, e.g. local notifications) lives in the
/// app's Platform Integration layer and must pass `ReminderSchedulerContract`.
///
/// Contract: each `schedule` returns a distinct ID that **never contains
/// user text** (IDs are logged as public); dates not after "now" throw
/// `.fireDateInPast`; cancelling an unknown ID throws `.unknownEvent`.
public protocol ReminderScheduler: Sendable {
    func schedule(_ reminder: Reminder, at fireDate: Date) async throws(SchedulingError) -> ScheduledEventID
    func cancel(_ eventID: ScheduledEventID) async throws(SchedulingError)
    func scheduledEventIDs() async throws(SchedulingError) -> Set<ScheduledEventID>
}

extension SchedulingError: CodedError {
    public var code: ErrorCode {
        switch self {
        case .permissionDenied: return ErrorCode(domain: "SCH", number: 1)
        case .fireDateInPast: return ErrorCode(domain: "SCH", number: 2)
        case .unknownEvent: return ErrorCode(domain: "SCH", number: 3)
        case .systemFailure: return ErrorCode(domain: "SCH", number: 4)
        }
    }
}
