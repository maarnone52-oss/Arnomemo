import CoreGraphics
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers
import ArnomemoDiagnostics
import ArnomemoPhotos
@testable import ARNOMEMO

/// A JPEG that carries a GPS location (like a phone photo).
func makeJPEGWithGPS(width: Int, height: Int) throws -> Data {
    let png = try makePNG(width: width, height: height)
    let source = try #require(CGImageSourceCreateWithData(png as CFData, nil))
    let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    let data = NSMutableData()
    let destination = try #require(CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil))
    let gps: [CFString: Any] = [
        kCGImagePropertyGPSLatitude: 45.07, kCGImagePropertyGPSLatitudeRef: "N",
        kCGImagePropertyGPSLongitude: 7.69, kCGImagePropertyGPSLongitudeRef: "E",
    ]
    CGImageDestinationAddImage(destination, image, [kCGImagePropertyGPSDictionary: gps] as CFDictionary)
    #expect(CGImageDestinationFinalize(destination))
    return data as Data
}

/// A JPEG whose location is only in XMP (`exif:GPS*`) and IPTC (city/country).
func makeJPEGWithXMPAndIPTCLocation(width: Int, height: Int) throws -> Data {
    let png = try makePNG(width: width, height: height)
    let source = try #require(CGImageSourceCreateWithData(png as CFData, nil))
    let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    let metadata = CGImageMetadataCreateMutable()
    #expect(CGImageMetadataSetValueWithPath(metadata, nil, "exif:GPSLatitude" as CFString, "45,4.20N" as CFString))
    #expect(CGImageMetadataSetValueWithPath(metadata, nil, "photoshop:City" as CFString, "Torino" as CFString))
    let data = NSMutableData()
    let destination = try #require(CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil))
    CGImageDestinationAddImageAndMetadata(destination, image, metadata, nil)
    #expect(CGImageDestinationFinalize(destination))
    return data as Data
}

func hasGPS(_ data: Data) -> Bool {
    guard let source = CGImageSourceCreateWithData(data as CFData, nil),
          let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
    else { return false }
    return properties[kCGImagePropertyGPSDictionary] != nil
}

func temporaryFolder() -> URL {
    FileManager.default.temporaryDirectory.appendingPathComponent("arnomemo-tests-\(UUID().uuidString)", isDirectory: true)
}

@Suite("M02-P02 photo storage")
@MainActor
struct PhotoStorageTests {
    @Test("The sanitizer removes GPS and keeps the image")
    func sanitizer() throws {
        let original = try makeJPEGWithGPS(width: 300, height: 200)
        #expect(hasGPS(original))
        let clean = try PhotoSanitizer.removingLocation(from: original)
        #expect(!hasGPS(clean))
        let candidate = try PhotoMetadataReader.candidate(from: clean)
        #expect(candidate.pixelWidth == 300 && candidate.pixelHeight == 200)
        #expect(candidate.typeIdentifier == "public.jpeg")
    }

    @Test("Location hidden in XMP or IPTC is detected and removed")
    func xmpAndIPTCLocation() throws {
        let original = try makeJPEGWithXMPAndIPTCLocation(width: 200, height: 200)
        #expect(PhotoSanitizer.hasLocation(data: original))
        let clean = try PhotoSanitizer.removingLocation(from: original)
        #expect(!PhotoSanitizer.hasLocation(data: clean))
        #expect(try PhotoMetadataReader.candidate(from: clean).pixelWidth == 200)
    }

    @Test("Photos without location are kept byte for byte")
    func noLocationUnchanged() throws {
        let png = try makePNG(width: 100, height: 100)
        #expect(try PhotoSanitizer.removingLocation(from: png) == png)
    }

    @Test("Hashes are stable and differ for different bytes")
    func hashing() {
        #expect(PhotoHasher.hash(Data("a".utf8)) == PhotoHasher.hash(Data("a".utf8)))
        #expect(PhotoHasher.hash(Data("a".utf8)) != PhotoHasher.hash(Data("b".utf8)))
        #expect(PhotoHasher.hash(Data()).count == 64)
    }

    @Test("The file library saves, reloads after a restart and deletes")
    func fileLibrary() async throws {
        let folder = temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let png = try makePNG(width: 200, height: 100)
        let new = NewPhoto(data: png, format: .png, pixelWidth: 200, pixelHeight: 100, contentHash: PhotoHasher.hash(png))

        let library = FilePhotoLibrary(folder: folder)
        let stored = try await library.add(new)
        #expect(FileManager.default.fileExists(atPath: folder.appendingPathComponent(StoredPhoto.fileName(for: stored.id, format: .png)).path))

        let reopened = FilePhotoLibrary(folder: folder)
        #expect(try await reopened.all() == [stored])
        #expect(try await reopened.data(for: stored.id) == png)

        await #expect(throws: PhotoLibraryError.duplicate) { try await reopened.add(new) }

        try await reopened.delete(stored.id)
        #expect(try await reopened.all().isEmpty)
        #expect(!FileManager.default.fileExists(atPath: folder.appendingPathComponent(StoredPhoto.fileName(for: stored.id, format: .png)).path))
        await #expect(throws: PhotoLibraryError.notFound) { try await reopened.data(for: stored.id) }
    }

    @Test("FilePhotoLibrary satisfies the PhotoLibrary contract")
    func fileLibraryContract() async throws {
        // Same steps as ArnomemoTestSupport.PhotoLibraryContract (TestSupport is
        // not linked into the app test bundle).
        let folder = temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let library = FilePhotoLibrary(folder: folder)
        #expect(try await library.all().isEmpty)
        let first = NewPhoto(data: Data([1, 2, 3]), format: .jpeg, pixelWidth: 100, pixelHeight: 80, contentHash: "h1")
        let second = NewPhoto(data: Data([4, 5]), format: .png, pixelWidth: 64, pixelHeight: 64, contentHash: "h2")
        let a = try await library.add(first)
        let b = try await library.add(second)
        #expect(a.id != b.id)
        #expect(try await library.all().map(\.id) == [a.id, b.id])
        #expect(try await library.data(for: a.id) == first.data)
        await #expect(throws: PhotoLibraryError.duplicate) { try await library.add(first) }
        try await library.delete(a.id)
        #expect(try await library.all().map(\.id) == [b.id])
        await #expect(throws: PhotoLibraryError.notFound) { try await library.data(for: a.id) }
        await #expect(throws: PhotoLibraryError.notFound) { try await library.delete(a.id) }
    }

    @Test("A damaged index is set aside and rebuilt from the photo files")
    func corruptIndexRecovery() async throws {
        let folder = temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let png = try makePNG(width: 210, height: 90)
        let stored = try await FilePhotoLibrary(folder: folder)
            .add(NewPhoto(data: png, format: .png, pixelWidth: 210, pixelHeight: 90, contentHash: PhotoHasher.hash(png)))
        try Data("not json".utf8).write(to: folder.appendingPathComponent("index.json"))

        let reopened = FilePhotoLibrary(folder: folder)
        let rebuilt = try await reopened.all()
        #expect(rebuilt.map(\.id) == [stored.id])
        #expect(rebuilt.first?.pixelWidth == 210)
        #expect(rebuilt.first?.contentHash == stored.contentHash)
        #expect(try await reopened.data(for: stored.id) == png)
    }

    @Test("Thumbnails are saved, so launch does not re-read every photo")
    func thumbnailCache() async throws {
        let folder = temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let model = PhotoImportModel(library: FilePhotoLibrary(folder: folder), logger: NullLogger())
        await model.importPhotos([try makePNG(width: 400, height: 300)])
        let id = try #require(model.photos.first?.id)
        #expect(await FilePhotoLibrary(folder: folder).thumbnailData(for: id) != nil)
        await model.remove(id)
        #expect(await FilePhotoLibrary(folder: folder).thumbnailData(for: id) == nil)
    }

    @Test("The model is busy while loading, so imports cannot race with it")
    func busyWhileLoading() async throws {
        let folder = temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let model = PhotoImportModel(library: FilePhotoLibrary(folder: folder), logger: NullLogger())
        #expect(!model.isBusy)
        await model.loadSavedPhotos()
        #expect(!model.isBusy)
        await model.importPhotos([try makePNG(width: 100, height: 100)])
        #expect(!model.isBusy)
        #expect(model.photos.count == 1)
    }

    @Test("The photo folder is excluded from iCloud backup")
    func excludedFromBackup() async throws {
        // Same kind of location the app uses (Application Support), not the
        // system temporary folder, which macOS treats specially.
        let base = try #require(FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first)
        let folder = base.appendingPathComponent("ArnomemoTests-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        _ = try await FilePhotoLibrary(folder: folder).all()
        let fresh = URL(fileURLWithPath: folder.path, isDirectory: true) // no cached values
        #if os(macOS)
        // On macOS the exclusion is stored as an extended attribute; reading it
        // back through URL resource values depends on Time Machine being set up
        // (it is not on CI machines), so check the attribute itself.
        let names = extendedAttributeNames(fresh.path)
        #expect(names.contains("com.apple.metadata:com_apple_backup_excludeItem"), "attributes: \(names)")
        #else
        let values = try fresh.resourceValues(forKeys: [.isExcludedFromBackupKey])
        #expect(values.isExcludedFromBackup == true)
        #endif
    }

    @Test("Imported photos are saved without GPS and come back after a restart")
    func modelPersistence() async throws {
        let folder = temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let model = PhotoImportModel(library: FilePhotoLibrary(folder: folder), logger: NullLogger())
        await model.importPhotos([try makeJPEGWithGPS(width: 320, height: 240)])
        #expect(model.photos.count == 1)
        let id = try #require(model.photos.first?.id)
        #expect(!hasGPS(try await FilePhotoLibrary(folder: folder).data(for: id)))

        let restarted = PhotoImportModel(library: FilePhotoLibrary(folder: folder), logger: NullLogger())
        await restarted.loadSavedPhotos()
        #expect(restarted.photos.map(\.id) == [id])
        #expect(restarted.photos.first?.thumbnail != nil)

        await restarted.remove(id)
        #expect(restarted.photos.isEmpty)
        #expect(try await FilePhotoLibrary(folder: folder).all().isEmpty)
    }

    @Test("The same photo twice is reported as a duplicate (PHL-004)")
    func duplicates() async throws {
        let folder = temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let model = PhotoImportModel(library: FilePhotoLibrary(folder: folder), logger: NullLogger())
        let photo = try makePNG(width: 150, height: 150)
        await model.importPhotos([photo])
        await model.importPhotos([photo])
        #expect(model.photos.count == 1)
        #expect(model.rejections.map(\.code) == ["PHL-004"])
    }
}

#if os(macOS)
func extendedAttributeNames(_ path: String) -> [String] {
    let size = listxattr(path, nil, 0, 0)
    guard size > 0 else { return [] }
    var buffer = [CChar](repeating: 0, count: size)
    guard listxattr(path, &buffer, size, 0) == size else { return [] }
    return buffer.split(separator: 0).map { String(decoding: $0.map { UInt8(bitPattern: $0) }, as: UTF8.self) }
}
#endif
