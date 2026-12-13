import CoreGraphics
import Foundation
import Observation
import ArnomemoDiagnostics
import ArnomemoPhotos

/// A photo accepted in this session (kept in memory; saving arrives in M02-P02).
/// Immutable; `CGImage` is thread-safe, so values can cross from the
/// background reader to the main actor.
struct ImportedPhoto: Identifiable, @unchecked Sendable {
    let id: PhotoID
    let data: Data
    let format: PhotoFormat
    let pixelWidth: Int
    let pixelHeight: Int
    /// Small preview made once at import (never the full image in lists).
    let thumbnail: CGImage?
}

/// A photo that was not imported, with its permanent error code.
struct PhotoRejection: Identifiable, Sendable {
    let id = UUID()
    let error: PhotoImportError
    var code: String { error.code.description }
}

/// Imports picked photos: reads them, applies the import policy and keeps
/// the accepted ones. Owned by the App (above the shell) and passed through
/// the environment, so it survives layout changes.
@Observable
@MainActor
final class PhotoImportModel {
    private(set) var photos: [ImportedPhoto] = []
    /// Rejections from the most recent import only.
    private(set) var rejections: [PhotoRejection] = []

    private let logger: any EventLogger
    private let policy: PhotoImportPolicy

    init(library: any PhotoLibrary, logger: any EventLogger, policy: PhotoImportPolicy = .standard) {
        self.logger = logger
        self.policy = policy
    }

    /// True while photos are being read (buttons are disabled meanwhile).
    private(set) var isImporting = false
    /// How many photos the most recent import added.
    private(set) var lastAddedCount = 0

    /// Reads and checks photos off the main thread, then adds the accepted
    /// ones. `unreadableCount` counts picked items whose data never arrived.
    func importPhotos(_ items: [Data], unreadableCount: Int = 0) async {
        isImporting = true
        defer { isImporting = false }
        rejections = []
        let policy = self.policy
        let results = await Task.detached(priority: .userInitiated) {
            PhotoImportModel.process(items, policy: policy)
        }.value

        var added = 0
        for result in results {
            switch result {
            case .success(let photo):
                photos.append(photo)
                added += 1
                logger.log(LogEvent(level: .info, category: .characters, name: "photo.import_accepted",
                                    metadata: ["format": .public(photo.format.rawValue)]))
            case .failure(let error):
                reject(error)
            }
        }
        for _ in 0..<unreadableCount { reject(.unreadable) }
        lastAddedCount = added
    }

    /// Pure work, safe to run on any thread.
    nonisolated static func process(_ items: [Data], policy: PhotoImportPolicy) -> [Result<ImportedPhoto, PhotoImportError>] {
        items.map { data in Result { () throws(PhotoImportError) -> ImportedPhoto in try processOne(data, policy: policy) } }
    }

    nonisolated static func processOne(_ data: Data, policy: PhotoImportPolicy) throws(PhotoImportError) -> ImportedPhoto {
        let candidate = try PhotoMetadataReader.candidate(from: data)
        let format = try policy.validate(candidate)
        return ImportedPhoto(
            id: PhotoID(), data: data, format: format,
            pixelWidth: candidate.pixelWidth, pixelHeight: candidate.pixelHeight,
            thumbnail: PhotoMetadataReader.thumbnail(from: data, maxPixelSize: 360)
        )
    }

    private func reject(_ error: PhotoImportError) {
        rejections.append(PhotoRejection(error: error))
        logger.log(LogEvent(level: .notice, category: .characters, name: "photo.import_rejected",
                            metadata: ["code": .public(error.code.description)]))
    }

    func remove(_ id: PhotoID) async {
        photos.removeAll { $0.id == id }
    }

    func loadSavedPhotos() async {}

}
