import Foundation
import ArnomemoPhotos

/// Small previews kept next to the photos, so launch does not re-read every
/// full photo.
protocol PhotoThumbnailStore: Sendable {
    func thumbnailData(for id: PhotoID) async -> Data?
    func storeThumbnail(_ data: Data, for id: PhotoID) async
}

/// Gives direct file access, so large images can be decoded from the file
/// instead of being read whole into memory.
protocol PhotoFileLocating: Sendable {
    func fileURL(for id: PhotoID) async -> URL?
}

/// Photos saved as files in the app's private container:
/// `Application Support/Photos/<id>.<ext>`, `<id>.thumb.jpg` and `index.json`.
/// The folder is excluded from iCloud/Time Machine backup and never synced.
/// Use one instance per folder (the index is cached).
actor FilePhotoLibrary: PhotoLibrary, PhotoThumbnailStore, PhotoFileLocating {
    static var defaultFolder: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("Photos", isDirectory: true)
    }

    /// Space kept free for the rest of the device when saving a photo.
    static let reservedSpace: Int64 = 100 * 1024 * 1024

    private let folder: URL
    private let freeSpace: @Sendable () -> Int64?
    private var cachedIndex: [StoredPhoto]?

    /// - Parameter freeSpace: bytes available for the app (injectable for
    ///   tests); `nil` means unknown, and saving is attempted.
    init(folder: URL, freeSpace: (@Sendable () -> Int64?)? = nil) {
        self.folder = folder
        self.freeSpace = freeSpace ?? { FilePhotoLibrary.availableCapacity(at: folder) }
    }

    /// Free space for "important" data, including purgeable space.
    nonisolated static func availableCapacity(at folder: URL) -> Int64? {
        let probe = FileManager.default.fileExists(atPath: folder.path) ? folder : folder.deletingLastPathComponent()
        // "Important usage" counts space the system can free (both platforms).
        let values = try? probe.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
        return values?.volumeAvailableCapacityForImportantUsage
    }

    // MARK: PhotoFileLocating

    func fileURL(for id: PhotoID) async -> URL? {
        guard let photo = try? loadIndex().first(where: { $0.id == id }) else { return nil }
        return fileURL(for: photo)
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
        if let free = freeSpace(), free < Int64(photo.data.count) + Self.reservedSpace { throw .notEnoughSpace }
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
            // A lost index must never hide (and later sweep away) saved photos.
            if hasPhotoFiles() { return try rebuildIndex() }
            cachedIndex = []
            return []
        }
        do {
            let index = try JSONDecoder().decode([StoredPhoto].self, from: Data(contentsOf: indexURL))
            cachedIndex = index
            removeOrphans(keeping: index)
            return index
        } catch {
            return try rebuildIndex()
        }
    }

    private func hasPhotoFiles() -> Bool {
        let files = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        return files.contains { name in
            let parts = name.components(separatedBy: ".")
            return parts.count == 2 && UUID(uuidString: parts[0]) != nil
                && PhotoFormat.allCases.contains { $0.fileExtension == parts[1] }
        }
    }

    /// Deletes photo and thumbnail files the index does not know (left by a
    /// crash between writing a photo and updating the index).
    private func removeOrphans(keeping index: [StoredPhoto]) {
        let known = Set(index.map { $0.id.rawValue.uuidString })
        let files = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        for name in files {
            let stem = (name.components(separatedBy: ".").first ?? "").uppercased()
            guard UUID(uuidString: stem) != nil, !known.contains(stem) else { continue }
            try? FileManager.default.removeItem(at: folder.appendingPathComponent(name))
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
