import Foundation
import ArnomemoDiagnostics

/// A point in editor coordinates. In the frame: points, origin at the frame
/// centre, y pointing down. In the photo: pixels, origin top-left, y down.
public struct EditorPoint: Sendable, Equatable, Codable {
    public var x: Double
    public var y: Double
    public init(x: Double, y: Double) { self.x = x; self.y = y }
    public static let zero = EditorPoint(x: 0, y: 0)

    var isFinite: Bool { x.isFinite && y.isFinite }
    static func + (a: EditorPoint, b: EditorPoint) -> EditorPoint { EditorPoint(x: a.x + b.x, y: a.y + b.y) }
    static func - (a: EditorPoint, b: EditorPoint) -> EditorPoint { EditorPoint(x: a.x - b.x, y: a.y - b.y) }
    static func * (a: EditorPoint, k: Double) -> EditorPoint { EditorPoint(x: a.x * k, y: a.y * k) }
    /// Rotated clockwise on screen (y down) by `radians`.
    func rotated(by radians: Double) -> EditorPoint {
        let c = cos(radians), s = sin(radians)
        return EditorPoint(x: x * c - y * s, y: x * s + y * c)
    }
}

public struct EditorSize: Sendable, Equatable, Codable {
    public var width: Double
    public var height: Double
    public init(width: Double, height: Double) { self.width = width; self.height = height }
    var isUsable: Bool { width.isFinite && height.isFinite && width > 0 && height > 0 }
}

/// Where the user put the photo in the frame. Independent of screen size:
/// `zoom` 1 = the photo just covers the frame; `rotation` in radians,
/// clockwise; `offset` = photo centre minus frame centre, in frame widths.
/// The frame centre always shows a point of the photo.
public struct PhotoPlacement: Sendable, Equatable, Codable {
    public var zoom: Double
    public var rotation: Double
    public var offset: EditorPoint
    public init(zoom: Double, rotation: Double, offset: EditorPoint) {
        self.zoom = zoom; self.rotation = rotation; self.offset = offset
    }
    public static let identity = PhotoPlacement(zoom: 1, rotation: 0, offset: .zero)
}

public enum EditorGeometryError: Error, Equatable, Sendable {
    /// The photo has no usable size (zero, negative or not a number).
    case invalidPhotoSize
    /// The frame has no usable size.
    case invalidFrameSize
}

extension EditorGeometryError: CodedError {
    public var code: ErrorCode {
        switch self {
        case .invalidPhotoSize: return ErrorCode(domain: "CHR", number: 101)
        case .invalidFrameSize: return ErrorCode(domain: "CHR", number: 102)
        }
    }
}

/// The manual placement of one photo in the editor frame: pure geometry,
/// deterministic, no image processing and no detection of any kind.
public struct EditorCanvas: Sendable, Equatable {
    public static let zoomRange: ClosedRange<Double> = 0.5...10
    /// Angles this close to a quarter turn snap to it.
    public static let snapTolerance = 3 * Double.pi / 180

    public let photoSize: EditorSize
    public let frameSize: EditorSize
    public private(set) var placement: PhotoPlacement = .identity

    public init(photoSize: EditorSize, frameSize: EditorSize, placement: PhotoPlacement = .identity)
        throws(EditorGeometryError) {
        guard photoSize.isUsable else { throw .invalidPhotoSize }
        guard frameSize.isUsable else { throw .invalidFrameSize }
        self.photoSize = photoSize
        self.frameSize = frameSize
        set(placement)
    }

    /// Points per photo pixel at zoom 1 (aspect fill).
    public var fillScale: Double { max(frameSize.width / photoSize.width, frameSize.height / photoSize.height) }
    /// Points per photo pixel now.
    public var displayScale: Double { fillScale * placement.zoom }
    /// Photo centre relative to the frame centre, in points.
    public var offsetInPoints: EditorPoint { placement.offset * frameSize.width }

    public mutating func pan(by delta: EditorPoint) {
        guard delta.isFinite else { return }
        var next = placement
        next.offset = placement.offset + delta * (1 / frameSize.width)
        set(next)
    }

    /// Zooms by `factor`, keeping the photo point under `anchor` (frame
    /// coordinates) where it is.
    public mutating func zoom(by factor: Double, around anchor: EditorPoint) {
        guard factor.isFinite, factor > 0, anchor.isFinite else { return }
        let newZoom = min(max(placement.zoom * factor, Self.zoomRange.lowerBound), Self.zoomRange.upperBound)
        let effective = newZoom / placement.zoom
        var next = placement
        next.zoom = newZoom
        next.offset = (anchor + (offsetInPoints - anchor) * effective) * (1 / frameSize.width)
        set(next)
    }

    /// Rotates clockwise by `radians` around `anchor` (frame coordinates).
    public mutating func rotate(by radians: Double, around anchor: EditorPoint) {
        guard radians.isFinite, anchor.isFinite else { return }
        let newRotation = Self.snapped(Self.normalized(placement.rotation + radians))
        let effective = newRotation - placement.rotation
        var next = placement
        next.rotation = newRotation
        next.offset = (anchor + (offsetInPoints - anchor).rotated(by: effective)) * (1 / frameSize.width)
        set(next)
    }

    /// Applies a placement after making it valid: non-finite parts keep the
    /// current value, zoom and offset are clamped, rotation is normalised.
    public mutating func set(_ newPlacement: PhotoPlacement) {
        var result = placement
        if newPlacement.zoom.isFinite {
            result.zoom = min(max(newPlacement.zoom, Self.zoomRange.lowerBound), Self.zoomRange.upperBound)
        }
        if newPlacement.rotation.isFinite {
            result.rotation = Self.snapped(Self.normalized(newPlacement.rotation))
        }
        let wanted = newPlacement.offset.isFinite ? newPlacement.offset : placement.offset
        result.offset = clampedOffset(wanted, zoom: result.zoom, rotation: result.rotation)
        placement = result
    }

    /// Keeps the frame centre on the photo: whatever the zoom or rotation,
    /// any point of the photo (even a corner) can be centred, and the frame
    /// centre never shows empty space. Unchanged when already valid.
    private func clampedOffset(_ offset: EditorPoint, zoom: Double, rotation: Double) -> EditorPoint {
        let scale = fillScale * zoom
        // Frame centre, seen from the photo centre, in photo pixels.
        let seen = (offset * (-frameSize.width)).rotated(by: -rotation) * (1 / scale)
        let halfW = photoSize.width / 2, halfH = photoSize.height / 2
        guard abs(seen.x) > halfW || abs(seen.y) > halfH else { return offset }
        let clamped = EditorPoint(x: min(max(seen.x, -halfW), halfW), y: min(max(seen.y, -halfH), halfH))
        return (clamped * scale).rotated(by: rotation) * (-1 / frameSize.width)
    }

    public mutating func reset() { placement = .identity }

    /// The photo pixel shown at a frame point.
    public func photoPoint(forFramePoint point: EditorPoint) -> EditorPoint {
        let local = (point - offsetInPoints).rotated(by: -placement.rotation) * (1 / displayScale)
        return local + EditorPoint(x: photoSize.width / 2, y: photoSize.height / 2)
    }

    /// Where a photo pixel appears in the frame.
    public func framePoint(forPhotoPoint point: EditorPoint) -> EditorPoint {
        let centred = point - EditorPoint(x: photoSize.width / 2, y: photoSize.height / 2)
        return (centred * displayScale).rotated(by: placement.rotation) + offsetInPoints
    }

    /// (−π, π].
    static func normalized(_ radians: Double) -> Double {
        var r = remainder(radians, 2 * Double.pi)
        if r <= -Double.pi { r += 2 * Double.pi }
        return r
    }

    static func snapped(_ radians: Double) -> Double {
        let quarter = Double.pi / 2
        let nearest = (radians / quarter).rounded() * quarter
        guard abs(radians - nearest) <= snapTolerance else { return radians }
        return normalized(nearest)
    }
}
