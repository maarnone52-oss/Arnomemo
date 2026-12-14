import Foundation

/// The shape cut out of the photo for a character. Raw values are
/// permanent (they are saved with the character): never rename them.
public enum MaskShape: String, CaseIterable, Sendable, Codable {
    case faceOval
    case circle
    case roundedSquare
    case square

    public static let `default` = MaskShape.faceOval
}

/// Lines that help the user line up a face by hand, in frame-centre
/// coordinates (y down). Nothing is detected: they are fixed proportions of
/// the mask.
public struct AlignmentGuides: Sendable, Equatable {
    /// Top and bottom of the mask (the centre line runs between them at x = 0).
    public let top: Double
    public let bottom: Double
    /// Where the eyes should go: 8 % of the mask height above the centre.
    public let eyeLineY: Double
    /// Where the mouth should go: 25 % of the mask height below the centre.
    public let mouthLineY: Double
}

/// A mask shape placed in the editor frame, centred, sized from the frame's
/// shorter side. `contains(_:)` is the single source of truth for what is
/// cut out of the photo.
public struct MaskLayout: Sendable, Equatable {
    public let shape: MaskShape
    public let size: EditorSize
    public let cornerRadius: Double

    public init(shape: MaskShape, frameSize: EditorSize) {
        self.shape = shape
        let usable = frameSize.width.isFinite && frameSize.height.isFinite
            && frameSize.width > 0 && frameSize.height > 0
        let base = usable ? min(frameSize.width, frameSize.height) : 0
        switch shape {
        case .faceOval:
            size = EditorSize(width: 0.72 * base, height: 0.94 * base)
            cornerRadius = 0
        case .circle:
            size = EditorSize(width: 0.94 * base, height: 0.94 * base)
            cornerRadius = 0
        case .roundedSquare:
            size = EditorSize(width: 0.94 * base, height: 0.94 * base)
            cornerRadius = 0.18 * 0.94 * base
        case .square:
            size = EditorSize(width: base, height: base)
            cornerRadius = 0
        }
    }

    /// Whether a frame point (frame-centre coordinates) is inside the mask.
    public func contains(_ point: EditorPoint) -> Bool {
        guard point.isFinite, size.width > 0, size.height > 0 else { return false }
        let a = size.width / 2, b = size.height / 2
        switch shape {
        case .faceOval, .circle:
            let nx = point.x / a, ny = point.y / b
            return nx * nx + ny * ny <= 1
        case .square:
            return abs(point.x) <= a && abs(point.y) <= b
        case .roundedSquare:
            let x = abs(point.x), y = abs(point.y)
            guard x <= a, y <= b else { return false }
            let cx = a - cornerRadius, cy = b - cornerRadius
            guard x > cx, y > cy else { return true }
            let dx = x - cx, dy = y - cy
            return dx * dx + dy * dy <= cornerRadius * cornerRadius
        }
    }

    public var guides: AlignmentGuides {
        let h = size.height
        return AlignmentGuides(top: -h / 2, bottom: h / 2, eyeLineY: -0.08 * h, mouthLineY: 0.25 * h)
    }
}
