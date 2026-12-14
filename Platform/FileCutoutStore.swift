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
            // No list: any textures found cannot be described any more; keep
            // them aside (never delete what the user may want back).
            recoverTextures()
            cachedIndex = []
            return []
        }
        do {
            let index = try JSONDecoder().decode([StoredCutout].self, from: Data(contentsOf: indexURL))
            cachedIndex = index
            removeOrphans(keeping: index)
            return index
        } catch {
            // Damaged list: set it aside, keep the textures aside, start again,
            // so saving keeps working.
            let aside = folder.appendingPathComponent("index-damaged-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.moveItem(at: indexURL, to: aside)
            recoverTextures()
            try saveIndex([])
            return []
        }
    }

    private func textureFiles() -> [String] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        return names.filter { name in
            let parts = name.components(separatedBy: ".")
            return parts.count == 2 && parts[1] == "png" && UUID(uuidString: parts[0]) != nil
        }
    }

    /// Moves every texture into `Recovered/`.
    private func recoverTextures() {
        let files = textureFiles()
        guard !files.isEmpty else { return }
        let recovered = folder.appendingPathComponent("Recovered", isDirectory: true)
        try? FileManager.default.createDirectory(at: recovered, withIntermediateDirectories: true)
        for name in files {
            try? FileManager.default.moveItem(at: folder.appendingPathComponent(name),
                                              to: recovered.appendingPathComponent(name))
        }
    }

    /// Deletes textures the list does not know (left by a crash between
    /// writing the texture and updating the list).
    private func removeOrphans(keeping index: [StoredCutout]) {
        let known = Set(index.map { $0.id.uuidString.uppercased() })
        for name in textureFiles() where !known.contains((name.components(separatedBy: ".").first ?? "").uppercased()) {
            try? FileManager.default.removeItem(at: folder.appendingPathComponent(name))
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
