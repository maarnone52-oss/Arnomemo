import Foundation
import ArnomemoPhotos
// RED skeleton: signatures only, behaviour intentionally wrong.
enum PhotoSanitizer { static func removingLocation(from data: Data) throws(PhotoImportError) -> Data { data } }
enum PhotoHasher { static func hash(_ data: Data) -> String { "" } }
actor FilePhotoLibrary: PhotoLibrary {
    init(folder: URL) {}
    static var defaultFolder: URL { FileManager.default.temporaryDirectory }
    func add(_ photo: NewPhoto) async throws(PhotoLibraryError) -> StoredPhoto { throw .storageUnavailable }
    func all() async throws(PhotoLibraryError) -> [StoredPhoto] { [] }
    func data(for id: PhotoID) async throws(PhotoLibraryError) -> Data { Data() }
    func delete(_ id: PhotoID) async throws(PhotoLibraryError) {}
}
