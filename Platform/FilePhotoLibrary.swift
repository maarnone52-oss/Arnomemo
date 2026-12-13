import Foundation
import ArnomemoPhotos

/// Small previews kept next to the photos, so launch does not re-read every
/// full photo.
protocol PhotoThumbnailStore: Sendable {
    func thumbnailData(for id: PhotoID) async -> Data?
    func storeThumbnail(_ data: Data, for id: PhotoID) async
}

/// Photos saved as files in the app's private container:
/// `Application Support/Photos/<id>.<ext>`, `<id>.thumb.jpg` and `index.json`.
/// The folder is excluded from iCloud/Time Machine backup and never synced.
/// Use one instance per folder (the index is cached).
actor FilePhotoLibrary: PhotoLibrary, PhotoThumbnailStore {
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

    private func thumbnailURL(for id: PhotoID) -> URL {
        folder.appendingPathComponent("\(id.rawValue.uuidString).thumb.jpg")
    }

    // MARK: PhotoThumbnailStore

    func thumbnailData(for id: PhotoID) async -> Data? {
        try? Data(contentsOf: thumbnailURL(for: id))
    }

    func storeThumbnail(_ data: Data, for id: PhotoID) async {
        try? data.write(to: thumbnailURL(for: id), options: Self.writeOptions)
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
        try? FileManager.default.removeItem(at: thumbnailURL(for: id))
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
            return try rebuildIndex()
        }
    }

    /// The index could not be read: keep it aside for inspection and rebuild
    /// the list from the photo files, so the library keeps working.
    private func rebuildIndex() throws(PhotoLibraryError) -> [StoredPhoto] {
        let aside = folder.appendingPathComponent("index-damaged-\(Int(Date().timeIntervalSince1970)).json")
        try? FileManager.default.moveItem(at: indexURL, to: aside)
        let files = (try? FileManager.default.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: [.creationDateKey])) ?? []
        var rebuilt: [StoredPhoto] = []
        for file in files {
            let name = file.deletingPathExtension().lastPathComponent
            guard let uuid = UUID(uuidString: name),
                  let format = PhotoFormat.allCases.first(where: { $0.fileExtension == file.pathExtension }),
                  let data = try? Data(contentsOf: file),
                  let candidate = try? PhotoMetadataReader.candidate(from: data)
            else { continue }
            let added = (try? file.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? Date()
            rebuilt.append(StoredPhoto(id: PhotoID(uuid), format: format, pixelWidth: candidate.pixelWidth,
                                       pixelHeight: candidate.pixelHeight, byteCount: data.count,
                                       addedAt: added, contentHash: PhotoHasher.hash(data)))
        }
        rebuilt.sort { $0.addedAt < $1.addedAt }
        try saveIndex(rebuilt)
        return rebuilt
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
