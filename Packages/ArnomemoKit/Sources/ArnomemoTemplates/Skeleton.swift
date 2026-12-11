import Foundation
import ArnomemoDomain
public enum TemplateValidationError: Error, Equatable, Sendable { case emptyName, invalidFrameRate(Int), invalidFrameCount(Int) }
public struct TemplateDescriptor: Hashable, Codable, Sendable { public let id: TemplateID; public let name: String; public let frameRate: Int; public let frameCount: Int
    public init(id: TemplateID, name: String, frameRate: Int, frameCount: Int) throws(TemplateValidationError) { self.id = id; self.name = name; self.frameRate = frameRate; self.frameCount = frameCount }
    public var duration: TimeInterval { 0 } }
public enum TemplateCatalogError: Error, Equatable, Sendable { case notFound(TemplateID), unreadable(String) }
public protocol TemplateCatalog: Sendable {
    func allTemplates() async throws(TemplateCatalogError) -> [TemplateDescriptor]
    func template(for id: TemplateID) async throws(TemplateCatalogError) -> TemplateDescriptor
}
