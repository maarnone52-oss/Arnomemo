import Foundation
import ArnomemoPhotos

/// Photos saved as files in the app's private container:
/// `Application Support/Photos/<id>.<ext>` plus `index.json`.
/// The folder is excluded from iCloud/Time Machine backup and never synced.
actor FilePhotoLibrary: PhotoLibrary {
    static var defaultFolder: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("Photos", isDirectory: true)
    }

    private let folder: URL
    private var cachedIndex: [StoredPhoto]?

    init(folder: URL) {
        self.folder = folder
    }

    private var indexURL: URL { folder.appendingPathComponent("index.json") }

    private func fileURL(for photo: StoredPhoto) -> URL {
        folder.appendingPathComponent(StoredPhoto.fileName(for: photo.id, format: photo.format))
    }

    // MARK: PhotoLibrary

    func add(_ photo: NewPhoto) async throws(PhotoLibraryError) -> StoredPhoto {
        var index = try loadIndex()
        if index.contains(where: { $0.contentHash == photo.contentHash }) { throw .duplicate }
        let stored = StoredPhoto(id: PhotoID(), format: photo.format, pixelWidth: photo.pixelWidth,
                                 pixelHeight: photo.pixelHeight, byteCount: photo.data.count,
                                 addedAt: Date(), contentHash: photo.contentHash)
        let url = fileURL(for: stored)
        do {
            try photo.data.write(to: url, options: Self.writeOptions)
        } catch {
            throw .storageUnavailable
        }
        index.append(stored)
        do {
            try saveIndex(index)
        } catch {
            try? FileManager.default.removeItem(at: url)
            throw error
        }
        return stored
    }

    func all() async throws(PhotoLibraryError) -> [StoredPhoto] {
        try loadIndex()
    }

    func data(for id: PhotoID) async throws(PhotoLibraryError) -> Data {
        guard let photo = try loadIndex().first(where: { $0.id == id }) else { throw .notFound }
        do {
            return try Data(contentsOf: fileURL(for: photo))
        } catch {
            throw .corrupted
        }
    }

    func delete(_ id: PhotoID) async throws(PhotoLibraryError) {
        var index = try loadIndex()
        guard let photo = index.first(where: { $0.id == id }) else { throw .notFound }
        index.removeAll { $0.id == id }
        try saveIndex(index)
        try? FileManager.default.removeItem(at: fileURL(for: photo))
    }

    // MARK: Storage

    private static var writeOptions: Data.WritingOptions {
        #if os(iOS)
        return [.atomic, .completeFileProtectionUntilFirstUserAuthentication]
        #else
        return [.atomic]
        #endif
    }

    private func loadIndex() throws(PhotoLibraryError) -> [StoredPhoto] {
        if let cachedIndex { return cachedIndex }
        try prepareFolder()
        guard FileManager.default.fileExists(atPath: indexURL.path) else {
            cachedIndex = []
            return []
        }
        do {
            let index = try JSONDecoder().decode([StoredPhoto].self, from: Data(contentsOf: indexURL))
            cachedIndex = index
            return index
        } catch {
            throw .corrupted
        }
    }

    private func saveIndex(_ index: [StoredPhoto]) throws(PhotoLibraryError) {
        do {
            try JSONEncoder().encode(index).write(to: indexURL, options: Self.writeOptions)
            cachedIndex = index
        } catch {
            throw .storageUnavailable
        }
    }

    private func prepareFolder() throws(PhotoLibraryError) {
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
