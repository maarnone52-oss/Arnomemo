import Foundation
import ArnomemoDomain

public enum SchedulingModule {
    public static let descriptor = ModuleDescriptor(name: "Scheduling", dependencies: ["Domain", "Persistence"])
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
/// Contract: each `schedule` returns a distinct ID; dates not after "now"
/// throw `.fireDateInPast`; cancelling an unknown ID throws `.unknownEvent`.
public protocol ReminderScheduler: Sendable {
    func schedule(_ reminder: Reminder, at fireDate: Date) async throws(SchedulingError) -> ScheduledEventID
    func cancel(_ eventID: ScheduledEventID) async throws(SchedulingError)
    func scheduledEventIDs() async throws(SchedulingError) -> Set<ScheduledEventID>
}
