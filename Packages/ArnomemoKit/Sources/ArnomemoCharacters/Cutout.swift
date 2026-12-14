import Foundation
import ArnomemoDiagnostics

// RED skeleton: API only, behaviour intentionally wrong.

public struct CutoutPlan: Sendable, Equatable {
    public static let defaultTextureSide = 0
    public let outputWidth: Int
    public let outputHeight: Int
    public init(photoSize: EditorSize, placement: PhotoPlacement, mask: MaskShape,
                textureSide: Int = 512) throws(EditorGeometryError) {
        outputWidth = 1; outputHeight = 1
    }
    public func photoPoint(outputX: Double, outputY: Double) -> EditorPoint { .zero }
    public func alpha(x: Int, y: Int) -> Double { 0.5 }
    public func alphaMask() -> [UInt8] { [] }
}

public struct CutoutRecipe: Sendable, Equatable, Codable {
    public let photoID: UUID
    public let placement: PhotoPlacement
    public let mask: MaskShape
    public let textureSide: Int
    public let createdAt: Date
    public init(photoID: UUID, placement: PhotoPlacement, mask: MaskShape, textureSide: Int, createdAt: Date) {
        self.photoID = photoID; self.placement = placement; self.mask = mask
        self.textureSide = textureSide; self.createdAt = createdAt
    }
}

public struct StoredCutout: Sendable, Equatable, Codable, Identifiable {
    public let id: UUID
    public let recipe: CutoutRecipe
    public let pixelWidth: Int
    public let pixelHeight: Int
    public init(id: UUID, recipe: CutoutRecipe, pixelWidth: Int, pixelHeight: Int) {
        self.id = id; self.recipe = recipe; self.pixelWidth = pixelWidth; self.pixelHeight = pixelHeight
    }
}

public enum CutoutStoreError: Error, Equatable, Sendable {
    case storageUnavailable
    case notFound
}

extension CutoutStoreError: CodedError {
    public var code: ErrorCode { ErrorCode(domain: "CHR", number: 0) }
}

/// Saved cut-out textures (PNG) with the recipe that made them.
public protocol CutoutStore: Sendable {
    func save(png: Data, recipe: CutoutRecipe, pixelWidth: Int, pixelHeight: Int)
        async throws(CutoutStoreError) -> StoredCutout
    func all() async throws(CutoutStoreError) -> [StoredCutout]
    func pngData(for id: UUID) async throws(CutoutStoreError) -> Data
    func delete(_ id: UUID) async throws(CutoutStoreError)
}
