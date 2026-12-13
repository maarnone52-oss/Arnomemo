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
    /// True while photos are being read or saved (buttons are disabled).
    private(set) var isImporting = false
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

    /// Loads the saved photos once (at launch).
    func loadSavedPhotos() async {
        guard !loadedSavedPhotos else { return }
        loadedSavedPhotos = true
        do {
            let stored = try await library.all()
            var loaded: [ImportedPhoto] = []
            for photo in stored {
                let data = try? await library.data(for: photo.id)
                let thumbnail = await Self.makeThumbnail(data).image
                loaded.append(ImportedPhoto(id: photo.id, format: photo.format, pixelWidth: photo.pixelWidth,
                                            pixelHeight: photo.pixelHeight, thumbnail: thumbnail))
            }
            photos = loaded
            logger.log(LogEvent(level: .info, category: .characters, name: "photo.library_loaded",
                                metadata: ["count": .public(String(loaded.count))]))
        } catch {
            reject(.libraryFailed(error))
        }
    }

    /// Checks, cleans (no GPS) and saves picked photos.
    /// `unreadableCount` / `tooLargeCount` count picked items that were
    /// refused before their data was read.
    func importPhotos(_ items: [Data], unreadableCount: Int = 0, tooLargeCount: Int = 0) async {
        isImporting = true
        defer { isImporting = false }
        rejections = []
        loadedSavedPhotos = true
        let policy = self.policy
        let prepared = await Task.detached(priority: .userInitiated) {
            items.map { data in Result { () throws(PhotoImportError) -> PreparedPhoto in try Self.prepare(data, policy: policy) } }
        }.value

        var added = 0
        for result in prepared {
            switch result {
            case .success(let photo):
                do {
                    let stored = try await library.add(photo.newPhoto)
                    photos.append(ImportedPhoto(id: stored.id, format: stored.format, pixelWidth: stored.pixelWidth,
                                                pixelHeight: stored.pixelHeight, thumbnail: photo.thumbnail))
                    added += 1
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
        for _ in 0..<unreadableCount { reject(.importFailed(.unreadable)) }
        for _ in 0..<tooLargeCount { reject(.importFailed(.fileTooLarge)) }
        lastAddedCount = added
    }

    func remove(_ id: PhotoID) async {
        rejections = []
        do {
            try await library.delete(id)
            photos.removeAll { $0.id == id }
            logger.log(LogEvent(level: .info, category: .characters, name: "photo.deleted",
                                metadata: ["photo": .public(id.rawValue.uuidString)]))
        } catch {
            reject(.libraryFailed(error))
        }
    }

    // MARK: Off-main-thread work

    struct PreparedPhoto: @unchecked Sendable {
        let newPhoto: NewPhoto
        let thumbnail: CGImage?
    }

    nonisolated static func prepare(_ data: Data, policy: PhotoImportPolicy) throws(PhotoImportError) -> PreparedPhoto {
        let candidate = try PhotoMetadataReader.candidate(from: data)
        let format = try policy.validate(candidate)
        let clean = try PhotoSanitizer.removingLocation(from: data)
        return PreparedPhoto(
            newPhoto: NewPhoto(data: clean, format: format, pixelWidth: candidate.pixelWidth,
                               pixelHeight: candidate.pixelHeight, contentHash: PhotoHasher.hash(clean)),
            thumbnail: PhotoMetadataReader.thumbnail(from: clean, maxPixelSize: 360)
        )
    }

    nonisolated private static func makeThumbnail(_ data: Data?) async -> ThumbnailBox {
        guard let data else { return ThumbnailBox(nil) }
        return await Task.detached(priority: .utility) {
            ThumbnailBox(PhotoMetadataReader.thumbnail(from: data, maxPixelSize: 360))
        }.value
    }

    private func reject(_ reason: PhotoRejection.Reason) {
        let rejection = PhotoRejection(reason: reason)
        rejections.append(rejection)
        logger.log(LogEvent(level: .notice, category: .characters, name: "photo.import_rejected",
                            metadata: ["code": .public(rejection.code)]))
    }
}

/// Carries a `CGImage` out of a detached task.
private struct ThumbnailBox: @unchecked Sendable {
    let image: CGImage?
    init(_ image: CGImage?) { self.image = image }
}

extension PhotoLibraryError {
    var message: LocalizedStringKey {
        switch self {
        case .duplicate: return LocalizedStringKey("This photo is already in your library.")
        case .storageUnavailable: return LocalizedStringKey("The photo could not be saved on this device.")
        case .corrupted: return LocalizedStringKey("The saved photos could not be read.")
        case .notFound: return LocalizedStringKey("This photo is no longer available.")
        }
    }
}
