import CoreGraphics
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers
import ArnomemoDiagnostics
import ArnomemoPhotos
@testable import ARNOMEMO

/// Builds a small PNG in memory (no files, no network).
func makePNG(width: Int, height: Int) throws -> Data {
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    let context = try #require(CGContext(
        data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
        space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ))
    context.setFillColor(CGColor(red: 1, green: 0.79, blue: 0.29, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    let image = try #require(context.makeImage())
    let data = NSMutableData()
    let destination = try #require(CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil))
    CGImageDestinationAddImage(destination, image, nil)
    #expect(CGImageDestinationFinalize(destination))
    return data as Data
}

/// Builds a JPEG whose pixels are landscape but whose EXIF orientation says
/// "rotate 90°" (how iPhone stores portrait photos).
func makeRotatedJPEG(width: Int, height: Int) throws -> Data {
    let png = try makePNG(width: width, height: height)
    let source = try #require(CGImageSourceCreateWithData(png as CFData, nil))
    let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    let data = NSMutableData()
    let destination = try #require(CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil))
    CGImageDestinationAddImage(destination, image, [kCGImagePropertyOrientation: 6] as CFDictionary)
    #expect(CGImageDestinationFinalize(destination))
    return data as Data
}

@Suite("M02-P01 photo import")
@MainActor
struct PhotoImportTests {
    @Test("The metadata reader finds type and pixel size without decoding")
    func readerPNG() throws {
        let data = try makePNG(width: 320, height: 200)
        let candidate = try PhotoMetadataReader.candidate(from: data)
        #expect(candidate.typeIdentifier == "public.png")
        #expect(candidate.pixelWidth == 320)
        #expect(candidate.pixelHeight == 200)
        #expect(candidate.byteCount == data.count)
    }

    @Test("Portrait photos stored rotated report their upright size")
    func readerOrientation() throws {
        let candidate = try PhotoMetadataReader.candidate(from: try makeRotatedJPEG(width: 400, height: 300))
        #expect(candidate.typeIdentifier == "public.jpeg")
        #expect(candidate.pixelWidth == 300)
        #expect(candidate.pixelHeight == 400)
    }

    @Test("Unreadable data is rejected with PHO-005")
    func readerGarbage() {
        #expect(throws: PhotoImportError.unreadable) {
            try PhotoMetadataReader.candidate(from: Data("not an image".utf8))
        }
        #expect(throws: PhotoImportError.unreadable) { try PhotoMetadataReader.candidate(from: Data()) }
    }

    @Test("Importing keeps good photos, reports bad ones and logs only codes")
    func modelImport() async throws {
        let logger = RecordingTestLogger()
        let model = PhotoImportModel(library: FilePhotoLibrary(folder: temporaryFolder()), logger: logger)
        let good = try makePNG(width: 300, height: 300)
        let tiny = try makePNG(width: 10, height: 10)

        await model.importPhotos([good, tiny, Data("junk".utf8)])

        #expect(model.photos.count == 1)
        #expect(model.photos.first?.format == .png)
        #expect(model.photos.first?.pixelWidth == 300)
        #expect(model.rejections.map(\.code) == ["PHO-003", "PHO-005"])
        // An import first loads the saved photos (so nothing can race), then saves.
        #expect(logger.names == ["photo.library_loaded", "photo.saved", "photo.import_rejected", "photo.import_rejected"])
        #expect(logger.metadataKeys.isSubset(of: ["format", "code", "photo", "count"]))
        #expect(!model.isBusy)
        #expect(model.lastAddedCount == 1)
    }

    @Test("A new import clears the previous rejections")
    func rejectionsReset() async throws {
        let model = PhotoImportModel(library: FilePhotoLibrary(folder: temporaryFolder()), logger: NullLogger())
        await model.importPhotos([Data("junk".utf8)])
        #expect(model.rejections.count == 1)
        await model.importPhotos([try makePNG(width: 100, height: 100)])
        #expect(model.rejections.isEmpty)
        #expect(model.photos.count == 1)
    }

    @Test("Removing a photo drops it from the list")
    func remove() async throws {
        let model = PhotoImportModel(library: FilePhotoLibrary(folder: temporaryFolder()), logger: NullLogger())
        await model.importPhotos([try makePNG(width: 100, height: 100), try makePNG(width: 120, height: 100)])
        let first = try #require(model.photos.first)
        await model.remove(first.id)
        #expect(model.photos.count == 1)
        #expect(model.photos.first?.pixelWidth == 120)
    }

    @Test("Items the picker could not deliver are reported as unreadable")
    func unreadableItems() async {
        let model = PhotoImportModel(library: FilePhotoLibrary(folder: temporaryFolder()), logger: NullLogger())
        await model.importPhotos([], unreadableCount: 2)
        #expect(model.rejections.map(\.code) == ["PHO-005", "PHO-005"])
        #expect(model.lastAddedCount == 0)
    }
}

/// Minimal logger for app tests (TestSupport is not linked into the app tests).
final class RecordingTestLogger: EventLogger, @unchecked Sendable {
    private let lock = NSLock()
    private var events: [LogEvent] = []
    func log(_ event: LogEvent) { lock.lock(); events.append(event); lock.unlock() }
    var names: [String] { lock.lock(); defer { lock.unlock() }; return events.map(\.name) }
    /// Every metadata key used — must never include anything but safe keys.
    var metadataKeys: Set<String> {
        lock.lock(); defer { lock.unlock() }
        return Set(events.flatMap { $0.metadata.keys })
    }
}
