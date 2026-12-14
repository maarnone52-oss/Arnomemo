import CoreGraphics
import Foundation
import Testing
import ArnomemoDiagnostics
import ArnomemoPhotos
@testable import ARNOMEMO

/// Wraps a FilePhotoLibrary and counts full-photo reads.
actor CountingLibrary: PhotoLibrary, PhotoThumbnailStore, PhotoFileLocating {
    let base: FilePhotoLibrary
    private(set) var fullReads = 0
    init(folder: URL) { base = FilePhotoLibrary(folder: folder) }

    func add(_ photo: NewPhoto) async throws(PhotoLibraryError) -> StoredPhoto { try await base.add(photo) }
    func all() async throws(PhotoLibraryError) -> [StoredPhoto] { try await base.all() }
    func data(for id: PhotoID) async throws(PhotoLibraryError) -> Data {
        fullReads += 1
        return try await base.data(for: id)
    }
    func delete(_ id: PhotoID) async throws(PhotoLibraryError) { try await base.delete(id) }
    func thumbnailData(for id: PhotoID) async -> Data? { await base.thumbnailData(for: id) }
    func storeThumbnail(_ data: Data, for id: PhotoID) async { await base.storeThumbnail(data, for: id) }
    func fileURL(for id: PhotoID) async -> URL? { await base.fileURL(for: id) }
}

@Suite("M02-P04 edge cases & memory")
@MainActor
struct EdgeCaseTests {
    @Test("Saving is refused when the device is almost full (PHL-005), nothing is written")
    func notEnoughSpace() async throws {
        let folder = temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let library = FilePhotoLibrary(folder: folder, freeSpace: { 50 * 1024 * 1024 })
        let png = try makePNG(width: 100, height: 100)
        await #expect(throws: PhotoLibraryError.notEnoughSpace) {
            try await library.add(NewPhoto(data: png, format: .png, pixelWidth: 100, pixelHeight: 100, contentHash: "x"))
        }
        #expect(try await library.all().isEmpty)
        let files = try FileManager.default.contentsOfDirectory(atPath: folder.path).filter { $0 != "index.json" }
        #expect(files.isEmpty)
    }

    @Test("Files left by an interrupted save are cleaned up; saved photos stay")
    func orphans() async throws {
        let folder = temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let png = try makePNG(width: 100, height: 100)
        let kept = try await FilePhotoLibrary(folder: folder)
            .add(NewPhoto(data: png, format: .png, pixelWidth: 100, pixelHeight: 100, contentHash: "k"))
        let stray = folder.appendingPathComponent("\(UUID().uuidString).jpg")
        let strayThumb = folder.appendingPathComponent("\(UUID().uuidString).thumb.jpg")
        try Data([1, 2, 3]).write(to: stray)
        try Data([4]).write(to: strayThumb)

        let reopened = FilePhotoLibrary(folder: folder)
        #expect(try await reopened.all().map(\.id) == [kept.id])
        #expect(!FileManager.default.fileExists(atPath: stray.path))
        #expect(!FileManager.default.fileExists(atPath: strayThumb.path))
        #expect(try await reopened.data(for: kept.id) == png)
    }

    @Test("Launch with many photos uses saved thumbnails only (no full reads)")
    func launchUsesThumbnails() async throws {
        let folder = temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let importer = PhotoImportModel(library: FilePhotoLibrary(folder: folder), logger: NullLogger())
        await importer.importPhotos((0..<30).map { i in try! makePNG(width: 64 + i * 13, height: 80) })
        let saved = importer.photos.count
        #expect(saved == 30)

        let counting = CountingLibrary(folder: folder)
        let relaunched = PhotoImportModel(library: counting, logger: NullLogger())
        await relaunched.loadSavedPhotos()
        #expect(relaunched.photos.count == saved)
        #expect(relaunched.photos.allSatisfy { $0.thumbnail != nil })
        #expect(await counting.fullReads == 0)
    }

    @Test("The large image is decoded from the file, not read whole into memory")
    func largeImageFromFile() async throws {
        let folder = temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let counting = CountingLibrary(folder: folder)
        let model = PhotoImportModel(library: counting, logger: NullLogger())
        await model.importPhotos([try makePNG(width: 2600, height: 1300)])
        let id = try #require(model.photos.first?.id)
        let image = try #require(await model.largeImage(for: id))
        #expect(image.width == 2048 && image.height == 1024)
        #expect(await counting.fullReads == 0)
    }

    @Test("Identical problems are grouped with a count, in first-seen order")
    func groupedRejections() async throws {
        let folder = temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let model = PhotoImportModel(library: FilePhotoLibrary(folder: folder), logger: NullLogger())
        await model.importPhotos([try makePNG(width: 10, height: 10), try makePNG(width: 11, height: 11),
                                  Data("junk".utf8), try makePNG(width: 12, height: 12)])
        #expect(model.rejectionGroups.map(\.code) == ["PHO-003", "PHO-005"])
        #expect(model.rejectionGroups.map(\.count) == [3, 1])
    }
}

@Suite("M02-P04 review fixes")
@MainActor
struct EdgeCaseReviewTests {
    private func png(_ i: Int) throws -> Data { try makePNG(width: 64 + i * 13, height: 80) }
    private func newPhoto(_ data: Data, _ hash: String) -> NewPhoto {
        NewPhoto(data: data, format: .png, pixelWidth: 100, pixelHeight: 80, contentHash: hash)
    }

    @Test("A lost index never deletes the photos: they are found again, even after a new photo")
    func lostIndexKeepsPhotos() async throws {
        let folder = temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let first = try await FilePhotoLibrary(folder: folder).add(newPhoto(try png(1), "a"))
        try FileManager.default.removeItem(at: folder.appendingPathComponent("index.json"))

        let second = try await FilePhotoLibrary(folder: folder).add(newPhoto(try png(2), "b"))
        let relaunched = FilePhotoLibrary(folder: folder)
        let ids = Set(try await relaunched.all().map(\.id))
        #expect(ids == [first.id, second.id])
        #expect(try await relaunched.data(for: first.id) == (try png(1)))
    }

    @Test("Unknown free space lets the save go ahead; exactly enough space is enough")
    func freeSpaceEdges() async throws {
        let folder = temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        _ = try await FilePhotoLibrary(folder: folder, freeSpace: { nil }).add(newPhoto(try png(1), "a"))
        let data = try png(2)
        let exact = Int64(data.count) + FilePhotoLibrary.reservedSpace
        _ = try await FilePhotoLibrary(folder: folder, freeSpace: { exact }).add(newPhoto(data, "b"))
        #expect(try await FilePhotoLibrary(folder: folder).all().count == 2)
    }

    @Test("A lost thumbnail is rebuilt from the file at launch, without a full read")
    func lostThumbnailNoFullRead() async throws {
        let folder = temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let model = PhotoImportModel(library: FilePhotoLibrary(folder: folder), logger: NullLogger())
        await model.importPhotos([try png(1), try png(2)])
        let thumbs = try FileManager.default.contentsOfDirectory(atPath: folder.path).filter { $0.hasSuffix(".thumb.jpg") }
        #expect(thumbs.count == 2)
        for name in thumbs { try FileManager.default.removeItem(at: folder.appendingPathComponent(name)) }

        let counting = CountingLibrary(folder: folder)
        let relaunched = PhotoImportModel(library: counting, logger: NullLogger())
        await relaunched.loadSavedPhotos()
        #expect(relaunched.photos.count == 2)
        #expect(relaunched.photos.allSatisfy { $0.thumbnail != nil })
        #expect(await counting.fullReads == 0)
    }

    @Test("The repeat count is translated and spoken in words")
    func countLocalized() throws {
        let italian = try #require(Bundle.main.path(forResource: "it", ofType: "lproj").flatMap(Bundle.init(path:)))
        #expect(L10n.string("(%lld)", bundle: italian) == "(%lld)")
        #expect(L10n.string("%lld times", bundle: italian) == "%lld volte")
    }
}
