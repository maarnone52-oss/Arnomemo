import CoreGraphics
import Foundation
import Observation
import SwiftUI
import ArnomemoCharacters
import ArnomemoDiagnostics

/// A saved cut-out with its decoded texture (small: at most 512 px).
struct SavedCutout: Identifiable, @unchecked Sendable {
    let id: UUID
    let recipe: CutoutRecipe
    let image: CGImage?
}

/// The user's cut-outs, newest first. Owned by the App and injected through
/// the environment. Cutting and saving happen off the main thread, one at a
/// time.
@Observable
@MainActor
final class CutoutLibraryModel {
    private(set) var cutouts: [SavedCutout] = []
    private(set) var isBusy = false
    /// The last problem, shown under the button that caused it.
    private(set) var problem: LocalizedStringKey?

    private let store: any CutoutStore
    private let logger: any EventLogger

    init(store: any CutoutStore, logger: any EventLogger) {
        self.store = store
        self.logger = logger
    }

    private enum Action { case load, save, delete }

    func load() async {
        problem = nil
        do throws(CutoutStoreError) {
            let stored = try await store.all()
            var loaded: [SavedCutout] = []
            for item in stored.reversed() {
                let data = try? await store.pngData(for: item.id)
                let image = await Self.decode(data)
                loaded.append(SavedCutout(id: item.id, recipe: item.recipe, image: image.image))
            }
            cutouts = loaded
        } catch {
            report(error, during: .load)
        }
    }

    /// Cuts the photo as placed and saves the texture. `nil` if it failed
    /// (the reason is in `problem`) or another save is running.
    func save(photoID: UUID, fileURL: URL, placement: PhotoPlacement, mask: MaskShape) async -> SavedCutout? {
        guard !isBusy else { return nil }
        isBusy = true
        problem = nil
        defer { isBusy = false }
        let made = await Task.detached(priority: .userInitiated) { () -> TextureBox in
            guard let image = TextureExtractor.extract(fileURL: fileURL, placement: placement, mask: mask),
                  let png = TextureExtractor.pngData(image)
            else { return TextureBox(image: nil, png: nil) }
            return TextureBox(image: image, png: png)
        }.value
        guard let image = made.image, let png = made.png else {
            problem = "This photo could not be cut out."
            logger.log(LogEvent(level: .error, category: .characters, name: "cutout.failed",
                                metadata: ["mask": .public(mask.rawValue)]))
            return nil
        }
        let recipe = CutoutRecipe(photoID: photoID, placement: placement, mask: mask,
                                  textureSide: CutoutPlan.defaultTextureSide, createdAt: Date())
        do throws(CutoutStoreError) {
            let stored = try await store.save(png: png, recipe: recipe, pixelWidth: image.width, pixelHeight: image.height)
            let saved = SavedCutout(id: stored.id, recipe: recipe, image: image)
            cutouts.insert(saved, at: 0)
            logger.log(LogEvent(level: .info, category: .characters, name: "cutout.saved",
                                metadata: ["mask": .public(mask.rawValue)]))
            return saved
        } catch {
            report(error, during: .save)
            return nil
        }
    }

    func delete(_ id: UUID) async -> Bool {
        guard !isBusy else { return false }
        isBusy = true
        problem = nil
        defer { isBusy = false }
        do throws(CutoutStoreError) {
            try await store.delete(id)
            cutouts.removeAll { $0.id == id }
            return true
        } catch {
            report(error, during: .delete)
            return false
        }
    }

    private func report(_ error: CutoutStoreError, during action: Action) {
        switch (error, action) {
        case (.notFound, _): problem = "This cut-out is no longer available."
        case (.storageUnavailable, .load): problem = "The saved cut-outs could not be read."
        case (.storageUnavailable, .save): problem = "The cut-out could not be saved on this device."
        case (.storageUnavailable, .delete): problem = "The cut-out could not be deleted."
        }
        logger.log(LogEvent(level: .error, category: .characters, name: "cutout.store_failed",
                            metadata: ["code": .public(error.code.description)]))
    }

    private struct TextureBox: @unchecked Sendable {
        let image: CGImage?
        let png: Data?
    }

    private struct ImageBox: @unchecked Sendable { let image: CGImage? }

    nonisolated private static func decode(_ data: Data?) async -> ImageBox {
        guard let data else { return ImageBox(image: nil) }
        return await Task.detached(priority: .utility) {
            ImageBox(image: PhotoMetadataReader.thumbnail(from: data, maxPixelSize: 512))
        }.value
    }
}
