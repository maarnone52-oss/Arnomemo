import Foundation
import ArnomemoDomain
import ArnomemoPersistence
public enum SchedulingError: Error, Equatable, Sendable { case permissionDenied, fireDateInPast(Date), unknownEvent(ScheduledEventID), systemFailure(String) }
public protocol ReminderScheduler: Sendable {
    func schedule(_ reminder: Reminder, at fireDate: Date) async throws(SchedulingError) -> ScheduledEventID
    func cancel(_ eventID: ScheduledEventID) async throws(SchedulingError)
    func scheduledEventIDs() async throws(SchedulingError) -> Set<ScheduledEventID>
}
public enum ReminderLifecycleError: Error, Equatable, Sendable { case noUpcomingOccurrence, scheduling(SchedulingError), persistence(PersistenceError) }
public struct ReminderLifecycle: Sendable {
    public init(repository: any ReminderRepository, scheduler: any ReminderScheduler, dateProvider: any DateProvider, calendar: Calendar) {}
    public func activate(_ reminder: Reminder) async throws(ReminderLifecycleError) -> ScheduledEventID { throw .noUpcomingOccurrence }
    public func deactivate(_ id: ReminderID) async throws(ReminderLifecycleError) {}
}
