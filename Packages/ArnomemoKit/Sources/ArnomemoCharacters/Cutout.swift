import Foundation
import ArnomemoDiagnostics

/// How to cut a texture out of a photo: the frame becomes a square of
/// `textureSide` pixels and the output is the mask's bounding box in it.
/// Pure geometry (no image code), so it is tested on every platform; the
/// app draws with Core Graphics through `photoPoint` and `alphaMask`.
public struct CutoutPlan: Sendable, Equatable {
    public static let defaultTextureSide = 512
    public static let minimumTextureSide = 16

    public let outputWidth: Int
    public let outputHeight: Int
    private let canvas: EditorCanvas
    private let layout: MaskLayout

    /// - Parameter photoSize: the size of the decoded photo actually drawn.
    ///   The placement is resolution independent, so any decoded size of the
    ///   same (upright) photo gives the same picture.
    public init(photoSize: EditorSize, placement: PhotoPlacement, mask: MaskShape,
                textureSide: Int = CutoutPlan.defaultTextureSide) throws(EditorGeometryError) {
        guard textureSide >= Self.minimumTextureSide else { throw .invalidFrameSize }
        let frame = EditorSize(width: Double(textureSide), height: Double(textureSide))
        canvas = try EditorCanvas(photoSize: photoSize, frameSize: frame, placement: placement)
        layout = MaskLayout(shape: mask, frameSize: frame)
        outputWidth = Int((layout.size.width - 1e-9).rounded(.up))
        outputHeight = Int((layout.size.height - 1e-9).rounded(.up))
    }

    /// Output pixels per photo pixel (to decode the photo no larger than needed).
    public var outputPixelsPerPhotoPixel: Double { canvas.displayScale }

    /// The photo pixel under an output position (top-left origin, pixel
    /// centres at +0.5).
    public func photoPoint(outputX: Double, outputY: Double) -> EditorPoint {
        canvas.photoPoint(forFramePoint: framePoint(outputX, outputY))
    }

    /// Coverage of an output pixel by the mask, 0…1 (4 × 4 samples), so
    /// the edge is soft instead of jagged.
    public func alpha(x: Int, y: Int) -> Double {
        var inside = 0
        for sy in 0..<4 {
            for sx in 0..<4 {
                let point = framePoint(Double(x) + (Double(sx) + 0.5) / 4, Double(y) + (Double(sy) + 0.5) / 4)
                if layout.contains(point) { inside += 1 }
            }
        }
        return Double(inside) / 16
    }

    /// `outputWidth × outputHeight` alpha bytes, top row first.
    public func alphaMask() -> [UInt8] {
        var bytes = [UInt8](repeating: 0, count: outputWidth * outputHeight)
        for y in 0..<outputHeight {
            for x in 0..<outputWidth {
                bytes[y * outputWidth + x] = UInt8((alpha(x: x, y: y) * 255).rounded())
            }
        }
        return bytes
    }

    private func framePoint(_ x: Double, _ y: Double) -> EditorPoint {
        EditorPoint(x: x - Double(outputWidth) / 2, y: y - Double(outputHeight) / 2)
    }
}

/// Everything needed to cut the same texture again later.
public struct CutoutRecipe: Sendable, Equatable, Codable {
    public let photoID: UUID
    public let placement: PhotoPlacement
    public let mask: MaskShape
    public let textureSide: Int
    public let createdAt: Date

    public init(photoID: UUID, placement: PhotoPlacement, mask: MaskShape, textureSide: Int, createdAt: Date) {
        self.photoID = photoID
        self.placement = placement
        self.mask = mask
        self.textureSide = textureSide
        self.createdAt = createdAt
    }
}

/// A saved cut-out texture. It is an independent copy: deleting the photo
/// it came from keeps it.
public struct StoredCutout: Sendable, Equatable, Codable, Identifiable {
    public let id: UUID
    public let recipe: CutoutRecipe
    public let pixelWidth: Int
    public let pixelHeight: Int

    public init(id: UUID, recipe: CutoutRecipe, pixelWidth: Int, pixelHeight: Int) {
        self.id = id
        self.recipe = recipe
        self.pixelWidth = pixelWidth
        self.pixelHeight = pixelHeight
    }
}

public enum CutoutStoreError: Error, Equatable, Sendable {
    /// The cut-out could not be written or the saved list could not be read.
    case storageUnavailable
    /// No cut-out with that identifier.
    case notFound
}

extension CutoutStoreError: CodedError {
    public var code: ErrorCode {
        switch self {
        case .storageUnavailable: return ErrorCode(domain: "CHR", number: 201)
        case .notFound: return ErrorCode(domain: "CHR", number: 202)
        }
    }
}

/// Saved cut-out textures (PNG) with the recipe that made them, oldest first.
public protocol CutoutStore: Sendable {
    func save(png: Data, recipe: CutoutRecipe, pixelWidth: Int, pixelHeight: Int)
        async throws(CutoutStoreError) -> StoredCutout
    func all() async throws(CutoutStoreError) -> [StoredCutout]
    func pngData(for id: UUID) async throws(CutoutStoreError) -> Data
    func delete(_ id: UUID) async throws(CutoutStoreError)
}
