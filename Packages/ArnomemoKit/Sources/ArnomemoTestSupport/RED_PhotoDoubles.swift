import Foundation
import ArnomemoPhotos
// RED skeleton
public actor InMemoryPhotoLibrary: PhotoLibrary {
    public init(allowsDuplicates: Bool = false) {}
    public func add(_ photo: NewPhoto) async throws(PhotoLibraryError) -> StoredPhoto { throw .storageUnavailable }
    public func all() async throws(PhotoLibraryError) -> [StoredPhoto] { [] }
    public func data(for id: PhotoID) async throws(PhotoLibraryError) -> Data { Data() }
    public func delete(_ id: PhotoID) async throws(PhotoLibraryError) {}
}
public enum PhotoLibraryContract { public static func verify<L: PhotoLibrary>(make: () -> L) async throws { throw ContractViolation("RED") } }
