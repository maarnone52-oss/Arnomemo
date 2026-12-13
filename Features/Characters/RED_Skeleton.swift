import Foundation
import Observation
import ArnomemoDiagnostics
import ArnomemoPhotos
// RED skeleton: signatures only, behaviour intentionally wrong.
enum PhotoMetadataReader {
    static func candidate(from data: Data) throws(PhotoImportError) -> PhotoCandidate {
        PhotoCandidate(byteCount: 0, typeIdentifier: "", pixelWidth: 0, pixelHeight: 0)
    }
}
struct ImportedPhoto: Identifiable { let id = UUID(); let data: Data; let format: PhotoFormat; let pixelWidth: Int; let pixelHeight: Int }
struct PhotoRejection: Identifiable { let id = UUID(); let code: String }
@Observable @MainActor final class PhotoImportModel {
    private(set) var photos: [ImportedPhoto] = []
    private(set) var rejections: [PhotoRejection] = []
    init(logger: any EventLogger) {}
    func importPhotos(_ items: [Data]) {}
    func remove(_ id: UUID) {}
}
