import ArnomemoDiagnostics
import Foundation
import ArnomemoPhotos

/// In-memory `PhotoLibrary` for tests. `allowsDuplicates` exists only to
/// prove that `PhotoLibraryContract` catches a broken implementation.
public actor InMemoryPhotoLibrary: PhotoLibrary {
    private var photos: [StoredPhoto] = []
    private var bytes: [PhotoID: Data] = [:]
    private let allowsDuplicates: Bool

    public init(allowsDuplicates: Bool = false) { self.allowsDuplicates = allowsDuplicates }

    public func add(_ photo: NewPhoto) async throws(PhotoLibraryError) -> StoredPhoto {
        if !allowsDuplicates, photos.contains(where: { $0.contentHash == photo.contentHash }) { throw .duplicate }
        let stored = StoredPhoto(id: PhotoID(), format: photo.format, pixelWidth: photo.pixelWidth,
                                 pixelHeight: photo.pixelHeight, byteCount: photo.data.count,
                                 addedAt: Date(), contentHash: photo.contentHash)
        photos.append(stored)
        bytes[stored.id] = photo.data
        return stored
    }

    public func all() async throws(PhotoLibraryError) -> [StoredPhoto] { photos }

    public func data(for id: PhotoID) async throws(PhotoLibraryError) -> Data {
        guard let data = bytes[id] else { throw .notFound }
        return data
    }

    public func delete(_ id: PhotoID) async throws(PhotoLibraryError) {
        guard photos.contains(where: { $0.id == id }) else { throw .notFound }
        photos.removeAll { $0.id == id }
        bytes[id] = nil
    }
}

/// Behaviour every `PhotoLibrary` must have.
public enum PhotoLibraryContract {
    public static func verify<L: PhotoLibrary>(make: () -> L) async throws {
        let library = make()
        guard try await library.all().isEmpty else { throw ContractViolation("a new library must be empty") }

        let first = NewPhoto(data: Data([1, 2, 3]), format: .jpeg, pixelWidth: 100, pixelHeight: 80, contentHash: "h1")
        let second = NewPhoto(data: Data([4, 5]), format: .png, pixelWidth: 64, pixelHeight: 64, contentHash: "h2")
        let a = try await library.add(first)
        let b = try await library.add(second)
        guard a.id != b.id else { throw ContractViolation("each photo must get its own id") }
        guard try await library.all().map(\.id) == [a.id, b.id] else { throw ContractViolation("all() must list photos oldest first") }
        guard try await library.data(for: a.id) == first.data else { throw ContractViolation("data(for:) must return the saved bytes") }
        guard a.byteCount == 3, a.pixelWidth == 100, a.format == .jpeg else { throw ContractViolation("stored metadata must match") }

        let duplicate = await outcome { () async throws(PhotoLibraryError) in try await library.add(first) }
        guard case .failure(.duplicate) = duplicate else {
            throw ContractViolation("adding the same content twice must throw duplicate, got \(duplicate)")
        }

        try await library.delete(a.id)
        guard try await library.all().map(\.id) == [b.id] else { throw ContractViolation("delete must remove only that photo") }
        let missing = await outcome { () async throws(PhotoLibraryError) in try await library.data(for: a.id) }
        guard case .failure(.notFound) = missing else { throw ContractViolation("a deleted photo must be notFound, got \(missing)") }
        let deleteAgain = await outcome { () async throws(PhotoLibraryError) in try await library.delete(a.id) }
        guard case .failure(.notFound) = deleteAgain else { throw ContractViolation("deleting twice must throw notFound") }
    }
}
