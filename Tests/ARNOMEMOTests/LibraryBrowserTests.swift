import Foundation
import Testing
import ArnomemoDiagnostics
import ArnomemoPhotos
@testable import ARNOMEMO

@Suite("M02-P03 library browser")
@MainActor
struct LibraryBrowserTests {
    private func model(_ folder: URL) -> PhotoImportModel {
        PhotoImportModel(library: FilePhotoLibrary(folder: folder), logger: NullLogger())
    }

    @Test("The grid lists photos newest first")
    func newestFirst() async throws {
        let folder = temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let model = model(folder)
        await model.importPhotos([try makePNG(width: 100, height: 100)])
        await model.importPhotos([try makePNG(width: 200, height: 100)])
        #expect(model.newestFirst.map(\.pixelWidth) == [200, 100])
    }

    @Test("Saved photos keep their date and size for the details")
    func savedDetails() async throws {
        let folder = temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let model = model(folder)
        let before = Date()
        await model.importPhotos([try makePNG(width: 120, height: 80)])
        let photo = try #require(model.photos.first)
        #expect(photo.addedAt >= before.addingTimeInterval(-1))
        #expect(photo.byteCount > 0)
    }

    @Test("The large image keeps the aspect ratio and is at most 2048 px")
    func largeImage() async throws {
        let folder = temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let model = model(folder)
        await model.importPhotos([try makePNG(width: 3000, height: 1500)])
        let id = try #require(model.photos.first?.id)
        let image = try #require(await model.largeImage(for: id))
        #expect(max(image.width, image.height) <= 2048)
        #expect(image.width == 2 * image.height)
        #expect(await model.largeImage(for: PhotoID()) == nil)
    }

    @Test("Details read naturally in English and Italian")
    func details() {
        let date = Date(timeIntervalSince1970: 1_800_000_000) // 15 Jan 2027
        let photo = ImportedPhoto(id: PhotoID(), format: .heic, pixelWidth: 3024, pixelHeight: 4032,
                                  byteCount: 2_500_000, addedAt: date, thumbnail: nil)
        let en = PhotoDetails(photo: photo, locale: Locale(identifier: "en_US"), timeZone: TimeZone(identifier: "Europe/Rome")!)
        #expect(en.dimensions == "3024 × 4032")
        #expect(en.megapixels == "12.2 MP")
        #expect(en.formatName == "HEIC")
        #expect(en.dateAdded.contains("2027"))
        let it = PhotoDetails(photo: photo, locale: Locale(identifier: "it_IT"), timeZone: TimeZone(identifier: "Europe/Rome")!)
        #expect(it.megapixels == "12,2 MP")
        #expect(it.dateAdded.contains("gen"))
    }

    @Test("Format names", arguments: [(PhotoFormat.jpeg, "JPEG"), (.heic, "HEIC"), (.heif, "HEIF"), (.png, "PNG")])
    func formatNames(format: PhotoFormat, name: String) {
        #expect(PhotoDetails.name(of: format) == name)
    }

    @Test("-ArnoOpenFirstPhoto is recognised")
    func launchOption() {
        #expect(LaunchOptions(arguments: ["A", "-ArnoOpenFirstPhoto"]).opensFirstPhoto)
        #expect(!LaunchOptions(arguments: ["A"]).opensFirstPhoto)
    }
}
