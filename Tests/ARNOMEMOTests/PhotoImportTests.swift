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

    @Test("Unreadable data is rejected with PHO-005")
    func readerGarbage() {
        #expect(throws: PhotoImportError.unreadable) {
            try PhotoMetadataReader.candidate(from: Data("not an image".utf8))
        }
        #expect(throws: PhotoImportError.unreadable) { try PhotoMetadataReader.candidate(from: Data()) }
    }

    @Test("Importing keeps good photos, reports bad ones and logs only codes")
    func modelImport() throws {
        let logger = RecordingTestLogger()
        let model = PhotoImportModel(logger: logger)
        let good = try makePNG(width: 300, height: 300)
        let tiny = try makePNG(width: 10, height: 10)

        model.importPhotos([good, tiny, Data("junk".utf8)])

        #expect(model.photos.count == 1)
        #expect(model.photos.first?.format == .png)
        #expect(model.photos.first?.pixelWidth == 300)
        #expect(model.rejections.map(\.code) == ["PHO-003", "PHO-005"])
        #expect(logger.names == ["photo.import_accepted", "photo.import_rejected", "photo.import_rejected"])
        #expect(!logger.hasDataPayload)
    }

    @Test("A new import clears the previous rejections")
    func rejectionsReset() throws {
        let model = PhotoImportModel(logger: NullLogger())
        model.importPhotos([Data("junk".utf8)])
        #expect(model.rejections.count == 1)
        model.importPhotos([try makePNG(width: 100, height: 100)])
        #expect(model.rejections.isEmpty)
        #expect(model.photos.count == 1)
    }

    @Test("Removing a photo drops it from the list")
    func remove() throws {
        let model = PhotoImportModel(logger: NullLogger())
        model.importPhotos([try makePNG(width: 100, height: 100), try makePNG(width: 120, height: 100)])
        let first = try #require(model.photos.first)
        model.remove(first.id)
        #expect(model.photos.count == 1)
        #expect(model.photos.first?.pixelWidth == 120)
    }
}

/// Minimal logger for app tests (TestSupport is not linked into the app tests).
final class RecordingTestLogger: EventLogger, @unchecked Sendable {
    private let lock = NSLock()
    private var events: [LogEvent] = []
    func log(_ event: LogEvent) { lock.lock(); events.append(event); lock.unlock() }
    var names: [String] { lock.lock(); defer { lock.unlock() }; return events.map(\.name) }
    /// True if any metadata value is long enough to be image data or a path.
    var hasDataPayload: Bool {
        lock.lock(); defer { lock.unlock() }
        return events.contains { $0.metadata.values.contains { value in
            switch value { case .public(let s), .private(let s): return s.count > 40 || s.contains("/") }
        } }
    }
}
