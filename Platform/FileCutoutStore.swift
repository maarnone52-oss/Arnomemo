import Foundation
import ArnomemoCharacters

/// Cut-out textures saved in the app's private container:
/// `Application Support/Cutouts/<id>.png` and `index.json` (oldest first).
/// Excluded from iCloud/Time Machine backup; never synced.
/// Use one instance per folder (the index is cached).
actor FileCutoutStore: CutoutStore {
    static var defaultFolder: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("Cutouts", isDirectory: true)
    }

    private let folder: URL
    private var cachedIndex: [StoredCutout]?

    init(folder: URL) { self.folder = folder }

    private var indexURL: URL { folder.appendingPathComponent("index.json") }
    private func fileURL(for id: UUID) -> URL { folder.appendingPathComponent("\(id.uuidString).png") }

    private static var writeOptions: Data.WritingOptions {
        #if os(iOS)
        return [.atomic, .completeFileProtectionUntilFirstUserAuthentication]
        #else
        return [.atomic]
        #endif
    }

    func save(png: Data, recipe: CutoutRecipe, pixelWidth: Int, pixelHeight: Int)
        async throws(CutoutStoreError) -> StoredCutout {
        var index = try loadIndex()
        let stored = StoredCutout(id: UUID(), recipe: recipe, pixelWidth: pixelWidth, pixelHeight: pixelHeight)
        do {
            try png.write(to: fileURL(for: stored.id), options: Self.writeOptions)
        } catch {
            throw .storageUnavailable
        }
        index.append(stored)
        do throws(CutoutStoreError) {
            try saveIndex(index)
        } catch {
            try? FileManager.default.removeItem(at: fileURL(for: stored.id))
            throw error
        }
        return stored
    }

    func all() async throws(CutoutStoreError) -> [StoredCutout] { try loadIndex() }

    func pngData(for id: UUID) async throws(CutoutStoreError) -> Data {
        guard try loadIndex().contains(where: { $0.id == id }) else { throw .notFound }
        do {
            return try Data(contentsOf: fileURL(for: id))
        } catch {
            throw .notFound
        }
    }

    func delete(_ id: UUID) async throws(CutoutStoreError) {
        var index = try loadIndex()
        guard let position = index.firstIndex(where: { $0.id == id }) else { throw .notFound }
        index.remove(at: position)
        try saveIndex(index)
        try? FileManager.default.removeItem(at: fileURL(for: id))
    }

    private func loadIndex() throws(CutoutStoreError) -> [StoredCutout] {
        if let cachedIndex { return cachedIndex }
        try prepareFolder()
        guard FileManager.default.fileExists(atPath: indexURL.path) else {
            cachedIndex = []
            return []
        }
        do {
            let index = try JSONDecoder().decode([StoredCutout].self, from: Data(contentsOf: indexURL))
            cachedIndex = index
            return index
        } catch {
            throw .storageUnavailable
        }
    }

    private func saveIndex(_ index: [StoredCutout]) throws(CutoutStoreError) {
        do {
            try JSONEncoder().encode(index).write(to: indexURL, options: Self.writeOptions)
            cachedIndex = index
        } catch {
            throw .storageUnavailable
        }
    }

    private func prepareFolder() throws(CutoutStoreError) {
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            var url = folder
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try url.setResourceValues(values)
        } catch {
            throw .storageUnavailable
        }
    }
}
