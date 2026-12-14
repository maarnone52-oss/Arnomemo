import CoreGraphics
import Foundation
import Observation
import ArnomemoCharacters
import ArnomemoDiagnostics

// RED skeleton: signatures only, behaviour intentionally wrong.
enum TextureExtractor {
    static func render(source: CGImage, plan: CutoutPlan) -> CGImage? { nil }
    static func pngData(_ image: CGImage) -> Data? { nil }
    static func extract(fileURL: URL, placement: PhotoPlacement, mask: MaskShape) -> CGImage? { nil }
}

actor FileCutoutStore: CutoutStore {
    init(folder: URL) {}
    func save(png: Data, recipe: CutoutRecipe, pixelWidth: Int, pixelHeight: Int)
        async throws(CutoutStoreError) -> StoredCutout { throw .storageUnavailable }
    func all() async throws(CutoutStoreError) -> [StoredCutout] { [] }
    func pngData(for id: UUID) async throws(CutoutStoreError) -> Data { throw .storageUnavailable }
    func delete(_ id: UUID) async throws(CutoutStoreError) {}
}

struct SavedCutout: Identifiable {
    let id: UUID
    let recipe: CutoutRecipe
    let image: CGImage?
}

@Observable
@MainActor
final class CutoutLibraryModel {
    private(set) var cutouts: [SavedCutout] = []
    private(set) var isBusy = false
    init(store: any CutoutStore, logger: any EventLogger) {}
    func load() async {}
    func save(photoID: UUID, fileURL: URL, placement: PhotoPlacement, mask: MaskShape) async -> SavedCutout? { nil }
    func delete(_ id: UUID) async -> Bool { false }
}
