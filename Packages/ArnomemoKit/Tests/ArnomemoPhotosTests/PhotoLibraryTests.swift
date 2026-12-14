import Foundation
import Testing
import ArnomemoDiagnostics
@testable import ArnomemoPhotos

@Suite("Photo library contract types")
struct PhotoLibraryTypeTests {
    @Test("Library error codes are PHL-001…005, unique and well-formed")
    func codes() {
        let codes = PhotoLibraryError.allCases.map(\.code)
        #expect(codes.map(\.description) == ["PHL-001", "PHL-002", "PHL-003", "PHL-004", "PHL-005"])
        #expect(codes.allSatisfy { $0.isWellFormed })
    }

    @Test("Stored photos survive a Codable round trip")
    func codable() throws {
        let photo = StoredPhoto(
            id: PhotoID(), format: .heic, pixelWidth: 3024, pixelHeight: 4032, byteCount: 1_234_567,
            addedAt: Date(timeIntervalSince1970: 1_800_000_000), contentHash: "abc123"
        )
        let decoded = try JSONDecoder().decode(StoredPhoto.self, from: JSONEncoder().encode(photo))
        #expect(decoded == photo)
    }

    @Test("Photo file names use the id and the format's extension")
    func fileName() {
        let id = PhotoID(UUID(uuidString: "00000000-0000-0000-0000-000000000007")!)
        #expect(StoredPhoto.fileName(for: id, format: .jpeg) == "00000000-0000-0000-0000-000000000007.jpg")
        #expect(StoredPhoto.fileName(for: id, format: .heic) == "00000000-0000-0000-0000-000000000007.heic")
        #expect(StoredPhoto.fileName(for: id, format: .heif) == "00000000-0000-0000-0000-000000000007.heif")
        #expect(StoredPhoto.fileName(for: id, format: .png) == "00000000-0000-0000-0000-000000000007.png")
    }
}
