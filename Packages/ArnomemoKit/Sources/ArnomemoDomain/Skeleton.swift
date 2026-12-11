import Foundation
// RED stage skeleton: signatures only, bodies intentionally wrong.
public enum DomainValidationError: Error, Equatable, Sendable {
    case emptyTitle, titleTooLong(maximum: Int), invalidTimeOfDay(hour: Int, minute: Int)
    case invalidTemplateID(String), invalidEventID, emptyDisplayName
}
public struct ModuleDescriptor: Equatable, Sendable { public let name: String; public let dependencies: [String]
    public init(name: String, dependencies: [String]) { self.name = name; self.dependencies = dependencies } }
public enum DomainModule { public static let descriptor = ModuleDescriptor(name: "", dependencies: ["x"]) }
public struct ReminderID: Hashable, Codable, Sendable { public let rawValue: UUID
    public init(_ rawValue: UUID = UUID()) { self.rawValue = rawValue } }
public struct CharacterID: Hashable, Codable, Sendable { public let rawValue: UUID
    public init(_ rawValue: UUID = UUID()) { self.rawValue = rawValue } }
public struct TemplateID: Hashable, Codable, Sendable { public let rawValue: String
    public init(_ rawValue: String) throws(DomainValidationError) { self.rawValue = rawValue } }
public struct ScheduledEventID: Hashable, Codable, Sendable { public let rawValue: String
    public init(_ rawValue: String) throws(DomainValidationError) { self.rawValue = rawValue } }
public struct TimeOfDay: Hashable, Codable, Sendable { public let hour: Int; public let minute: Int
    public init(hour: Int, minute: Int) throws(DomainValidationError) { self.hour = hour; self.minute = minute } }
public enum ReminderSchedule: Hashable, Codable, Sendable { case once(Date), daily(TimeOfDay)
    public func nextOccurrence(after date: Date, calendar: Calendar) -> Date? { nil } }
public struct CharacterReference: Hashable, Codable, Sendable { public let id: CharacterID; public let displayName: String
    public init(id: CharacterID, displayName: String) throws(DomainValidationError) { self.id = id; self.displayName = displayName } }
public struct Reminder: Hashable, Codable, Sendable {
    public let id: ReminderID; public let title: String; public let schedule: ReminderSchedule
    public let character: CharacterID?; public let template: TemplateID?
    public init(id: ReminderID = ReminderID(), title: String, schedule: ReminderSchedule, character: CharacterID? = nil, template: TemplateID? = nil) throws(DomainValidationError) {
        self.id = id; self.title = title; self.schedule = schedule; self.character = character; self.template = template } }
public protocol DateProvider: Sendable { var now: Date { get } }
