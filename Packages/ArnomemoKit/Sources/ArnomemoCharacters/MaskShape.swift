import Foundation

// RED skeleton: API only, behaviour intentionally wrong.

public enum MaskShape: String, CaseIterable, Sendable, Codable {
    case faceOval, circle, roundedSquare, square
    public static let `default` = MaskShape.square
}

public struct AlignmentGuides: Sendable, Equatable {
    public let top: Double
    public let bottom: Double
    public let eyeLineY: Double
    public let mouthLineY: Double
}

public struct MaskLayout: Sendable, Equatable {
    public let shape: MaskShape
    public let size: EditorSize
    public let cornerRadius: Double
    public init(shape: MaskShape, frameSize: EditorSize) {
        self.shape = shape; size = frameSize; cornerRadius = 0
    }
    public func contains(_ point: EditorPoint) -> Bool { false }
    public var guides: AlignmentGuides { AlignmentGuides(top: 0, bottom: 0, eyeLineY: 0, mouthLineY: 0) }
}
