import Foundation
import ArnomemoDiagnostics

// RED skeleton: API only, behaviour intentionally wrong.

public struct EditorPoint: Sendable, Equatable, Codable {
    public var x: Double
    public var y: Double
    public init(x: Double, y: Double) { self.x = x; self.y = y }
    public static let zero = EditorPoint(x: 0, y: 0)
}

public struct EditorSize: Sendable, Equatable, Codable {
    public var width: Double
    public var height: Double
    public init(width: Double, height: Double) { self.width = width; self.height = height }
}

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
    case invalidPhotoSize
    case invalidFrameSize
}

extension EditorGeometryError: CodedError {
    public var code: ErrorCode { ErrorCode(domain: "CHR", number: 0) }
}

public struct EditorCanvas: Sendable, Equatable {
    public static let zoomRange: ClosedRange<Double> = 0.5...10
    public let photoSize: EditorSize
    public let frameSize: EditorSize
    public private(set) var placement: PhotoPlacement

    public init(photoSize: EditorSize, frameSize: EditorSize, placement: PhotoPlacement = .identity)
        throws(EditorGeometryError) {
        self.photoSize = photoSize; self.frameSize = frameSize; self.placement = placement
    }

    public var fillScale: Double { 1 }
    public var displayScale: Double { 1 }
    public var offsetInPoints: EditorPoint { .zero }
    public mutating func pan(by delta: EditorPoint) {}
    public mutating func zoom(by factor: Double, around anchor: EditorPoint) {}
    public mutating func rotate(by radians: Double, around anchor: EditorPoint) {}
    public mutating func set(_ newPlacement: PhotoPlacement) {}
    public mutating func reset() {}
    public func photoPoint(forFramePoint point: EditorPoint) -> EditorPoint { .zero }
    public func framePoint(forPhotoPoint point: EditorPoint) -> EditorPoint { .zero }
}
