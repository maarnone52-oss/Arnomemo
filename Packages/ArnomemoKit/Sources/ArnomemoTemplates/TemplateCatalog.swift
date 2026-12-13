import Foundation
import ArnomemoDiagnostics
import ArnomemoDomain

public enum TemplatesModule {
    public static let descriptor = ModuleDescriptor(name: "Templates", dependencies: ["Diagnostics", "Domain"])
}

public enum TemplateValidationError: Error, Equatable, Sendable {
    case emptyName
    case invalidFrameRate(Int)
    case invalidFrameCount(Int)
}

/// Describes a deterministic animation template: a fixed number of frames at
/// a fixed frame rate. Keyframe data arrives with the animation milestone.
public struct TemplateDescriptor: Hashable, Codable, Sendable, Identifiable {
    public static let frameRateRange = 1...120

    public let id: TemplateID
    public let name: String
    public let frameRate: Int
    public let frameCount: Int

    public init(id: TemplateID, name: String, frameRate: Int, frameCount: Int) throws(TemplateValidationError) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw .emptyName }
        guard TemplateDescriptor.frameRateRange.contains(frameRate) else { throw .invalidFrameRate(frameRate) }
        guard frameCount >= 1 else { throw .invalidFrameCount(frameCount) }
        self.id = id
        self.name = trimmed
        self.frameRate = frameRate
        self.frameCount = frameCount
    }

    private enum CodingKeys: String, CodingKey { case id, name, frameRate, frameCount }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(
            id: c.decode(TemplateID.self, forKey: .id),
            name: c.decode(String.self, forKey: .name),
            frameRate: c.decode(Int.self, forKey: .frameRate),
            frameCount: c.decode(Int.self, forKey: .frameCount)
        )
    }

    /// Length in seconds.
    public var duration: TimeInterval { Double(frameCount) / Double(frameRate) }
}

public enum TemplateCatalogError: Error, Equatable, Sendable {
    case notFound(TemplateID)
    case unreadable(String)
}

/// Read-only source of templates bundled with the app (never downloaded).
public protocol TemplateCatalog: Sendable {
    func allTemplates() async throws(TemplateCatalogError) -> [TemplateDescriptor]
    func template(for id: TemplateID) async throws(TemplateCatalogError) -> TemplateDescriptor
}

extension TemplateValidationError: CodedError {
    public var code: ErrorCode {
        switch self {
        case .emptyName: return ErrorCode(domain: "TPL", number: 1)
        case .invalidFrameRate: return ErrorCode(domain: "TPL", number: 2)
        case .invalidFrameCount: return ErrorCode(domain: "TPL", number: 3)
        }
    }
}

extension TemplateCatalogError: CodedError {
    public var code: ErrorCode {
        switch self {
        case .notFound: return ErrorCode(domain: "TPL", number: 101)
        case .unreadable: return ErrorCode(domain: "TPL", number: 102)
        }
    }
}
