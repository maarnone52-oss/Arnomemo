import CoreGraphics
import Foundation
import Observation
import SwiftUI
import ArnomemoDiagnostics
import ArnomemoPhotos

/// A saved photo as the UI needs it: id, upright size and a small preview.
/// No photo bytes are kept in memory. Immutable; `CGImage` is thread-safe.
struct ImportedPhoto: Identifiable, @unchecked Sendable {
    let id: PhotoID
    let format: PhotoFormat
    let pixelWidth: Int
    let pixelHeight: Int
    let byteCount: Int
    let addedAt: Date
    let thumbnail: CGImage?
}

/// A photo that was not added, with its permanent error code.
struct PhotoRejection: Identifiable {
    enum Reason: Equatable {
        case importFailed(PhotoImportError)
        case libraryFailed(PhotoLibraryError)
    }

    let id = UUID()
    let reason: Reason

    var code: String {
        switch reason {
        case .importFailed(let error): return error.code.description
        case .libraryFailed(let error): return error.code.description
        }
    }

    var message: LocalizedStringKey {
        switch reason {
        case .importFailed(let error): return error.message
        case .libraryFailed(let error): return error.message
        }
    }
}

/// Identical rejections shown once with a count.
struct PhotoRejectionGroup: Identifiable {
    var id: String { code }
    let code: String
    let message: LocalizedStringKey
    var count: Int
}

/// Adds, lists and removes the user's photos. Reading, checking, GPS removal
/// and thumbnails run off the main thread; saving goes through the injected
/// `PhotoLibrary`. Owned by the App (above the shell) and passed through the
/// environment.
@Observable
@MainActor
final class PhotoImportModel {
    private(set) var photos: [ImportedPhoto] = []
    /// Rejections from the most recent action only.
    private(set) var rejections: [PhotoRejection] = []
    /// True while saved photos load or new ones are read and saved; adding
    /// and removing are disabled meanwhile, so nothing races.
    private(set) var isBusy = false
    /// How many photos the most recent import added.
    private(set) var lastAddedCount = 0

    let policy: PhotoImportPolicy
    private let library: any PhotoLibrary
    private let logger: any EventLogger
    private var loadedSavedPhotos = false

    init(library: any PhotoLibrary, logger: any EventLogger, policy: PhotoImportPolicy = .standard) {
        self.library = library
        self.logger = logger
        self.policy = policy
    }

    private var thumbnails: (any PhotoThumbnailStore)? { library as? any PhotoThumbnailStore }

    /// Loads the saved photos once (at launch), using saved thumbnails.
    func loadSavedPhotos() async {
        guard !loadedSavedPhotos else { return }
        loadedSavedPhotos = true
        isBusy = true
        defer { isBusy = false }
        do {
            let stored = try await library.all()
            var loaded: [ImportedPhoto] = []
            for photo in stored {
                loaded.append(ImportedPhoto(id: photo.id, format: photo.format, pixelWidth: photo.pixelWidth,
                                            pixelHeight: photo.pixelHeight, byteCount: photo.byteCount,
                                            addedAt: photo.addedAt, thumbnail: await thumbnail(for: photo.id)))
            }
            photos = loaded
            logger.log(LogEvent(level: .info, category: .characters, name: "photo.library_loaded",
                                metadata: ["count": .public(String(loaded.count))]))
        } catch {
            reject(.libraryFailed(error))
        }
    }

    // MARK: Import, one photo at a time (keeps memory low)

    /// Starts an import: clears messages, marks the model busy.
    func beginImport() async {
        await loadSavedPhotos()
        isBusy = true
        rejections = []
        lastAddedCount = 0
    }

    /// Checks, cleans (no location) and saves one picked photo.
    func importOne(_ data: Data) async {
        let policy = self.policy
        let prepared = await Task.detached(priority: .userInitiated) {
            Result { () throws(PhotoImportError) -> PreparedPhoto in try Self.prepare(data, policy: policy) }
        }.value
        switch prepared {
        case .success(let photo):
            do {
                let stored = try await library.add(photo.newPhoto)
                if let thumbnailData = photo.thumbnailData { await thumbnails?.storeThumbnail(thumbnailData, for: stored.id) }
                photos.append(ImportedPhoto(id: stored.id, format: stored.format, pixelWidth: stored.pixelWidth,
                                            pixelHeight: stored.pixelHeight, byteCount: stored.byteCount,
                                            addedAt: stored.addedAt, thumbnail: photo.thumbnail))
                lastAddedCount += 1
                logger.log(LogEvent(level: .info, category: .characters, name: "photo.saved",
                                    metadata: ["format": .public(stored.format.rawValue),
                                               "photo": .public(stored.id.rawValue.uuidString)]))
            } catch {
                reject(.libraryFailed(error))
            }
        case .failure(let error):
            reject(.importFailed(error))
        }
    }

    /// Ends an import, reporting items refused before their data was read.
    func endImport(unreadableCount: Int = 0, tooLargeCount: Int = 0) {
        for _ in 0..<unreadableCount { reject(.importFailed(.unreadable)) }
        for _ in 0..<tooLargeCount { reject(.importFailed(.fileTooLarge)) }
        isBusy = false
    }

    /// Convenience for a list already in memory (tests, sample photos).
    func importPhotos(_ items: [Data], unreadableCount: Int = 0, tooLargeCount: Int = 0) async {
        await beginImport()
        for data in items { await importOne(data) }
        endImport(unreadableCount: unreadableCount, tooLargeCount: tooLargeCount)
    }

    /// Deletes a photo. Returns `false` if nothing was deleted (busy, or the
    /// library failed — the failure is in `rejections`).
    @discardableResult
    func remove(_ id: PhotoID) async -> Bool {
        guard !isBusy else { return false }
        isBusy = true
        defer { isBusy = false }
        rejections = []
        do {
            try await library.delete(id)
            photos.removeAll { $0.id == id }
            logger.log(LogEvent(level: .info, category: .characters, name: "photo.deleted",
                                metadata: ["photo": .public(id.rawValue.uuidString)]))
            return true
        } catch .notFound {
            photos.removeAll { $0.id == id }
            return true
        } catch {
            reject(.libraryFailed(error))
            return false
        }
    }

    /// Direct file location, when the library offers it.
    func fileURL(for id: PhotoID) async -> URL? {
        await (library as? any PhotoFileLocating)?.fileURL(for: id)
    }

    /// Identical problems from the last action, counted, in first-seen order.
    /// Grouped by code: each code always has the same message (no payload).
    var rejectionGroups: [PhotoRejectionGroup] {
        var groups: [PhotoRejectionGroup] = []
        for rejection in rejections {
            if let index = groups.firstIndex(where: { $0.code == rejection.code }) {
                groups[index].count += 1
            } else {
                groups.append(PhotoRejectionGroup(code: rejection.code, message: rejection.message, count: 1))
            }
        }
        return groups
    }

    /// The saved bytes of a photo (for the detail screen).
    func libraryData(for id: PhotoID) async throws(PhotoLibraryError) -> Data {
        try await library.data(for: id)
    }

    /// Saved thumbnail if present; otherwise made once from the photo and saved.
    private func thumbnail(for id: PhotoID) async -> CGImage? {
        if let data = await thumbnails?.thumbnailData(for: id) {
            return await Self.decode(data).image
        }
        let made: ThumbnailBox
        if let url = await fileURL(for: id) {
            made = await Self.makeThumbnail(at: url)   // no full read into memory
        } else {
            guard let full = try? await library.data(for: id) else { return nil }
            made = await Self.makeThumbnail(full)
        }
        if let data = made.data { await thumbnails?.storeThumbnail(data, for: id) }
        return made.image
    }

    // MARK: Off-main-thread work

    struct PreparedPhoto: @unchecked Sendable {
        let newPhoto: NewPhoto
        let thumbnail: CGImage?
        let thumbnailData: Data?
    }

    nonisolated static func prepare(_ data: Data, policy: PhotoImportPolicy) throws(PhotoImportError) -> PreparedPhoto {
        let candidate = try PhotoMetadataReader.candidate(from: data)
        let format = try policy.validate(candidate)
        let clean = try PhotoSanitizer.removingLocation(from: data)
        let thumbnail = PhotoMetadataReader.thumbnail(from: clean, maxPixelSize: 360)
        return PreparedPhoto(
            newPhoto: NewPhoto(data: clean, format: format, pixelWidth: candidate.pixelWidth,
                               pixelHeight: candidate.pixelHeight, contentHash: PhotoHasher.hash(clean)),
            thumbnail: thumbnail,
            thumbnailData: thumbnail.flatMap(PhotoMetadataReader.jpegData)
        )
    }

    nonisolated private static func makeThumbnail(_ data: Data) async -> ThumbnailBox {
        await Task.detached(priority: .utility) {
            let image = PhotoMetadataReader.thumbnail(from: data, maxPixelSize: 360)
            return ThumbnailBox(image, data: image.flatMap(PhotoMetadataReader.jpegData))
        }.value
    }

    nonisolated private static func makeThumbnail(at url: URL) async -> ThumbnailBox {
        await Task.detached(priority: .utility) {
            let image = PhotoMetadataReader.thumbnail(at: url, maxPixelSize: 360)
            return ThumbnailBox(image, data: image.flatMap(PhotoMetadataReader.jpegData))
        }.value
    }

    nonisolated private static func decode(_ data: Data) async -> ThumbnailBox {
        await Task.detached(priority: .utility) {
            ThumbnailBox(PhotoMetadataReader.thumbnail(from: data, maxPixelSize: 360), data: data)
        }.value
    }

    private func reject(_ reason: PhotoRejection.Reason) {
        let rejection = PhotoRejection(reason: reason)
        rejections.append(rejection)
        logger.log(LogEvent(level: .notice, category: .characters, name: "photo.import_rejected",
                            metadata: ["code": .public(rejection.code)]))
    }
}

/// Carries a `CGImage` (and its JPEG bytes) out of a detached task.
private struct ThumbnailBox: @unchecked Sendable {
    let image: CGImage?
    let data: Data?
    init(_ image: CGImage?, data: Data?) { self.image = image; self.data = data }
}

extension PhotoLibraryError {
    var message: LocalizedStringKey {
        switch self {
        case .duplicate: return LocalizedStringKey("This photo is already in your library.")
        case .storageUnavailable: return LocalizedStringKey("The photo could not be saved on this device.")
        case .corrupted: return LocalizedStringKey("The saved photos could not be read.")
        case .notFound: return LocalizedStringKey("This photo is no longer available.")
        case .notEnoughSpace: return LocalizedStringKey("There is not enough free space on this device.")
        }
    }
}
