import Testing
import ArnomemoDiagnostics
@testable import ArnomemoPhotos

@Suite("Photo import policy")
struct PhotoImportPolicyTests {
    private let policy = PhotoImportPolicy.standard

    private func candidate(bytes: Int = 2_000_000, type: String = "public.jpeg", width: Int = 3000, height: Int = 2000) -> PhotoCandidate {
        PhotoCandidate(byteCount: bytes, typeIdentifier: type, pixelWidth: width, pixelHeight: height)
    }

    @Test("Accepts JPEG, HEIC, HEIF and PNG", arguments: [
        ("public.jpeg", PhotoFormat.jpeg), ("public.heic", .heic), ("public.heif", .heif), ("public.png", .png),
    ])
    func formats(type: String, format: PhotoFormat) throws {
        #expect(try policy.validate(candidate(type: type)) == format)
    }

    @Test("Rejects other formats", arguments: ["com.compuserve.gif", "public.tiff", "com.adobe.pdf", ""])
    func otherFormats(type: String) {
        #expect(throws: PhotoImportError.unsupportedFormat) { try policy.validate(candidate(type: type)) }
    }

    @Test("Rejects files over 50 MB")
    func tooLarge() throws {
        _ = try policy.validate(candidate(bytes: 50 * 1024 * 1024))
        #expect(throws: PhotoImportError.fileTooLarge) { try policy.validate(candidate(bytes: 50 * 1024 * 1024 + 1)) }
    }

    @Test("Rejects images with a side under 64 px")
    func tooSmall() throws {
        _ = try policy.validate(candidate(width: 64, height: 64))
        #expect(throws: PhotoImportError.imageTooSmall) { try policy.validate(candidate(width: 63, height: 500)) }
        #expect(throws: PhotoImportError.imageTooSmall) { try policy.validate(candidate(width: 500, height: 0)) }
    }

    @Test("Rejects images with a side over 12 000 px")
    func tooBig() throws {
        _ = try policy.validate(candidate(width: 12_000, height: 9_000))
        #expect(throws: PhotoImportError.imageTooLarge) { try policy.validate(candidate(width: 12_001, height: 100)) }
    }

    @Test("Error codes are well-formed and unique")
    func codes() {
        let codes = PhotoImportError.allCases.map(\.code)
        #expect(codes.count == 6)
        #expect(Set(codes).count == 6)
        #expect(codes.allSatisfy { $0.isWellFormed && $0.domain == "PHO" })
        #expect(PhotoImportError.unreadable.code.description == "PHO-005")
        #expect(PhotoImportError.locationNotRemovable.code.description == "PHO-006")
    }

    @Test("Photos module depends on Diagnostics and Domain")
    func descriptor() {
        #expect(PhotosModule.descriptor.name == "Photos")
        #expect(PhotosModule.descriptor.dependencies == ["Diagnostics", "Domain"])
    }
}
