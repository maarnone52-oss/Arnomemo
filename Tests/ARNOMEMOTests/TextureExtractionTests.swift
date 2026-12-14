import CoreGraphics
import Foundation
import ImageIO
import SwiftUI
import Testing
import UniformTypeIdentifiers
import ArnomemoCharacters
import ArnomemoDiagnostics
@testable import ARNOMEMO

/// 400 × 400 image: top-left red, top-right green, bottom-left blue, bottom-right white.
func makeQuadrantImage(side: Int = 400) -> CGImage {
    let ctx = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let h = CGFloat(side) / 2
    // Core Graphics origin is bottom-left: y >= h is the top half.
    ctx.setFillColor(red: 1, green: 0, blue: 0, alpha: 1); ctx.fill(CGRect(x: 0, y: h, width: h, height: h))
    ctx.setFillColor(red: 0, green: 1, blue: 0, alpha: 1); ctx.fill(CGRect(x: h, y: h, width: h, height: h))
    ctx.setFillColor(red: 0, green: 0, blue: 1, alpha: 1); ctx.fill(CGRect(x: 0, y: 0, width: h, height: h))
    ctx.setFillColor(red: 1, green: 1, blue: 1, alpha: 1); ctx.fill(CGRect(x: h, y: 0, width: h, height: h))
    return ctx.makeImage()!
}

/// RGBA bytes (premultiplied, sRGB), top row first.
func rgba(_ image: CGImage) -> (width: Int, pixels: [UInt8]) {
    var pixels = [UInt8](repeating: 0, count: image.width * image.height * 4)
    pixels.withUnsafeMutableBytes { buffer in
        let ctx = CGContext(data: buffer.baseAddress, width: image.width, height: image.height, bitsPerComponent: 8,
                            bytesPerRow: image.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    }
    return (image.width, pixels)
}

func pixel(_ data: (width: Int, pixels: [UInt8]), _ x: Int, _ y: Int) -> [UInt8] {
    let i = (y * data.width + x) * 4
    return Array(data.pixels[i..<i + 4])
}

func isColour(_ p: [UInt8], _ r: UInt8, _ g: UInt8, _ b: UInt8) -> Bool {
    func close(_ a: UInt8, _ b: UInt8) -> Bool { abs(Int(a) - Int(b)) <= 8 }
    return close(p[0], r) && close(p[1], g) && close(p[2], b) && p[3] == 255
}

@Suite("M03-P03 texture extraction")
@MainActor
struct TextureExtractionTests {
    @Test("Square mask, no change: colours land where they are in the photo")
    func identity() throws {
        let plan = try CutoutPlan(photoSize: EditorSize(width: 400, height: 400), placement: .identity, mask: .square)
        let out = try #require(TextureExtractor.render(source: makeQuadrantImage(), plan: plan))
        #expect(out.width == 512 && out.height == 512)
        let px = rgba(out)
        #expect(isColour(pixel(px, 100, 100), 255, 0, 0))
        #expect(isColour(pixel(px, 400, 100), 0, 255, 0))
        #expect(isColour(pixel(px, 100, 400), 0, 0, 255))
        #expect(isColour(pixel(px, 400, 400), 255, 255, 255))
    }

    @Test("Rotated a quarter turn clockwise: red moves to the top right")
    func rotated() throws {
        let plan = try CutoutPlan(photoSize: EditorSize(width: 400, height: 400),
                                  placement: PhotoPlacement(zoom: 1, rotation: Double.pi / 2, offset: .zero), mask: .square)
        let px = rgba(try #require(TextureExtractor.render(source: makeQuadrantImage(), plan: plan)))
        #expect(isColour(pixel(px, 400, 100), 255, 0, 0))
        #expect(isColour(pixel(px, 100, 100), 0, 0, 255))
    }

    @Test("Face oval: transparent corners, opaque centre, soft edge")
    func ovalAlpha() throws {
        let plan = try CutoutPlan(photoSize: EditorSize(width: 400, height: 400), placement: .identity, mask: .faceOval)
        let out = try #require(TextureExtractor.render(source: makeQuadrantImage(), plan: plan))
        #expect(out.width == plan.outputWidth && out.height == plan.outputHeight)
        let px = rgba(out)
        #expect(pixel(px, 0, 0)[3] == 0)
        #expect(pixel(px, out.width - 1, out.height - 1)[3] == 0)
        #expect(pixel(px, out.width / 4, out.height / 4 + 40)[3] == 255)
        let edge = pixel(px, 0, out.height / 2)[3]
        #expect(edge > 0 && edge < 255)
    }

    @Test("PNG keeps size and transparency, and carries no metadata")
    func png() throws {
        let plan = try CutoutPlan(photoSize: EditorSize(width: 400, height: 400), placement: .identity, mask: .circle)
        let out = try #require(TextureExtractor.render(source: makeQuadrantImage(), plan: plan))
        let data = try #require(TextureExtractor.pngData(out))
        let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
        #expect(CGImageSourceGetType(source) as String? == UTType.png.identifier)
        let decoded = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
        #expect(decoded.width == out.width && decoded.height == out.height)
        #expect(pixel(rgba(decoded), 0, 0)[3] == 0)
        let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] ?? [:]
        #expect(props[kCGImagePropertyGPSDictionary] == nil)
        #expect(props[kCGImagePropertyTIFFDictionary] == nil)
        #expect(props[kCGImagePropertyIPTCDictionary] == nil)
        // ImageIO may report a derived Exif block with the pixel size only.
        let exif = (props[kCGImagePropertyExifDictionary] as? [CFString: Any]) ?? [:]
        let allowed: Set<String> = [kCGImagePropertyExifPixelXDimension as String, kCGImagePropertyExifPixelYDimension as String,
                                    kCGImagePropertyExifColorSpace as String]
        #expect(Set(exif.keys.map { $0 as String }).isSubset(of: allowed), "\(exif.keys)")
    }

    @Test("Cutting from the saved file gives the same picture")
    func fromFile() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).png")
        defer { try? FileManager.default.removeItem(at: url) }
        try #require(TextureExtractor.pngData(makeQuadrantImage())).write(to: url)
        let out = try #require(TextureExtractor.extract(fileURL: url, placement: .identity, mask: .square))
        let px = rgba(out)
        #expect(out.width == 512)
        #expect(isColour(pixel(px, 100, 100), 255, 0, 0))
        #expect(isColour(pixel(px, 400, 400), 255, 255, 255))
    }

    @Test("Cut-outs are saved, listed newest first, kept after a relaunch, and deleted")
    func store() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let recipe = CutoutRecipe(photoID: UUID(), placement: .identity, mask: .circle, textureSide: 512, createdAt: Date())
        let store = FileCutoutStore(folder: folder)
        let first = try await store.save(png: Data([1, 2, 3]), recipe: recipe, pixelWidth: 10, pixelHeight: 10)
        let second = try await store.save(png: Data([4]), recipe: recipe, pixelWidth: 10, pixelHeight: 10)
        let reopened = FileCutoutStore(folder: folder)
        #expect(try await reopened.all().map(\.id) == [first.id, second.id])
        #expect(try await reopened.pngData(for: first.id) == Data([1, 2, 3]))
        try await reopened.delete(first.id)
        #expect(try await FileCutoutStore(folder: folder).all().map(\.id) == [second.id])
        await #expect(throws: CutoutStoreError.notFound) { try await reopened.pngData(for: first.id) }
        let values = try folder.resourceValues(forKeys: [.isExcludedFromBackupKey])
        #if os(iOS)
        #expect(values.isExcludedFromBackup == true)
        #endif
        _ = values
    }

    @Test("The model cuts and saves once, newest first, with a preview")
    func model() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathExtension("png")
        defer { try? FileManager.default.removeItem(at: url) }
        try #require(TextureExtractor.pngData(makeQuadrantImage())).write(to: url)
        let model = CutoutLibraryModel(store: FileCutoutStore(folder: folder), logger: NullLogger())
        let photoID = UUID()
        let saved = await model.save(photoID: photoID, fileURL: url, placement: .identity, mask: .faceOval)
        let cutout = try #require(saved)
        #expect(model.cutouts.first?.id == cutout.id)
        #expect(model.cutouts.first?.image != nil)
        #expect(!model.isBusy)
        _ = await model.save(photoID: photoID, fileURL: url, placement: .identity, mask: .circle)
        #expect(model.cutouts.count == 2)
        #expect(model.cutouts.first?.recipe.mask == .circle)

        let relaunched = CutoutLibraryModel(store: FileCutoutStore(folder: folder), logger: NullLogger())
        await relaunched.load()
        #expect(relaunched.cutouts.map(\.id) == model.cutouts.map(\.id))
        #expect(await relaunched.delete(cutout.id))
        #expect(relaunched.cutouts.count == 1)
    }

    @Test("Texts are translated")
    func strings() throws {
        let italian = try #require(Bundle.main.path(forResource: "it", ofType: "lproj").flatMap(Bundle.init(path:)))
        #expect(L10n.string("Save cut-out", bundle: italian) == "Salva ritaglio")
        #expect(L10n.string("Cut-out saved.", bundle: italian) == "Ritaglio salvato.")
        #expect(L10n.string("Cut-outs", bundle: italian) == "Ritagli")
    }
}

@Suite("M03-P03 review fixes")
@MainActor
struct TextureExtractionReviewTests {
    private func folder() -> URL { FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString) }
    private let recipe = CutoutRecipe(photoID: UUID(), placement: .identity, mask: .circle, textureSide: 512, createdAt: Date())

    @Test("Huge photos at high zoom are decoded at most 4096 px; small ones never upscaled")
    func decodeCap() {
        #expect(TextureExtractor.decodeSide(longest: 8064, outputPixelsPerPhotoPixel: 0.85) == 4096)
        #expect(TextureExtractor.decodeSide(longest: 4000, outputPixelsPerPhotoPixel: 0.064) == 320)
        #expect(TextureExtractor.decodeSide(longest: 4000, outputPixelsPerPhotoPixel: 0.01) == 256)
        #expect(TextureExtractor.decodeSide(longest: 200, outputPixelsPerPhotoPixel: 0.01) == 200)
    }

    @Test("A photo stored rotated (EXIF 6) is cut upright, as the editor shows it")
    func exifRotated() throws {
        // Same recipe as the photo-import tests: PNG → decoded → JPEG tagged 6.
        let png = try #require(TextureExtractor.pngData(makeQuadrantImage()))
        let decoded = try #require(CGImageSourceCreateWithData(png as CFData, nil)
            .flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) })
        let data = NSMutableData()
        let destination = try #require(CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(destination, decoded, [kCGImagePropertyOrientation: 6] as CFDictionary)
        #expect(CGImageDestinationFinalize(destination))
        let written = try #require(CGImageSourceCreateWithData(data as CFData, nil))
        let props = CGImageSourceCopyPropertiesAtIndex(written, 0, nil) as? [CFString: Any] ?? [:]
        try #require(props[kCGImagePropertyOrientation] as? Int == 6)
        let url = folder().appendingPathExtension("jpg")
        defer { try? FileManager.default.removeItem(at: url) }
        try (data as Data).write(to: url)
        let px = rgba(try #require(TextureExtractor.extract(fileURL: url, placement: .identity, mask: .square)))
        // Top-left red turned to the top right; bottom-left blue to the top left.
        #expect(isColour(pixel(px, 400, 100), 255, 0, 0), "\(pixel(px, 400, 100)) \(pixel(px, 100, 100)) \(pixel(px, 100, 400)) \(pixel(px, 400, 400))")
        #expect(isColour(pixel(px, 100, 100), 0, 0, 255))
    }

    @Test("The shared reader returns rotated photos upright (editor and cut-out)")
    func readerUpright() throws {
        let data = try makeRotatedJPEG(width: 400, height: 300)
        let url = folder().appendingPathExtension("jpg")
        defer { try? FileManager.default.removeItem(at: url) }
        try data.write(to: url)
        let source = try #require(CGImageSourceCreateWithURL(url as CFURL, nil))
        let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] ?? [:]
        let tiff = props[kCGImagePropertyTIFFDictionary] as? [CFString: Any] ?? [:]
        #expect(props[kCGImagePropertyOrientation] as? Int == 6,
                "top \(String(describing: props[kCGImagePropertyOrientation])) tiff \(String(describing: tiff[kCGImagePropertyTIFFOrientation]))")
        let image = try #require(PhotoMetadataReader.thumbnail(at: url, maxPixelSize: 400))
        #expect(image.width == 300 && image.height == 400, "\(image.width)×\(image.height)")
        let fromData = try #require(PhotoMetadataReader.thumbnail(from: data, maxPixelSize: 400))
        #expect(fromData.width == 300 && fromData.height == 400, "\(fromData.width)×\(fromData.height)")
    }

    @Test("A damaged list never blocks saving; old textures are kept aside")
    func damagedIndex() async throws {
        let dir = folder()
        defer { try? FileManager.default.removeItem(at: dir) }
        let old = try await FileCutoutStore(folder: dir).save(png: Data([1]), recipe: recipe, pixelWidth: 1, pixelHeight: 1)
        try Data("not json".utf8).write(to: dir.appendingPathComponent("index.json"))
        let store = FileCutoutStore(folder: dir)
        let new = try await store.save(png: Data([2]), recipe: recipe, pixelWidth: 1, pixelHeight: 1)
        #expect(try await store.all().map(\.id) == [new.id])
        let recovered = dir.appendingPathComponent("Recovered").appendingPathComponent("\(old.id.uuidString).png")
        #expect(FileManager.default.fileExists(atPath: recovered.path))
    }

    @Test("Textures left by an interrupted save are cleaned up")
    func orphans() async throws {
        let dir = folder()
        defer { try? FileManager.default.removeItem(at: dir) }
        let kept = try await FileCutoutStore(folder: dir).save(png: Data([1]), recipe: recipe, pixelWidth: 1, pixelHeight: 1)
        let stray = dir.appendingPathComponent("\(UUID().uuidString).png")
        try Data([9]).write(to: stray)
        let reopened = FileCutoutStore(folder: dir)
        #expect(try await reopened.all().map(\.id) == [kept.id])
        #expect(!FileManager.default.fileExists(atPath: stray.path))
        #expect(try await reopened.pngData(for: kept.id) == Data([1]))
    }

    @Test("Two quick saves make one cut-out; problems are specific and cleared")
    func busyAndProblems() async throws {
        let dir = folder()
        defer { try? FileManager.default.removeItem(at: dir) }
        let url = dir.appendingPathExtension("png")
        defer { try? FileManager.default.removeItem(at: url) }
        try #require(TextureExtractor.pngData(makeQuadrantImage())).write(to: url)
        let model = CutoutLibraryModel(store: FileCutoutStore(folder: dir), logger: NullLogger())
        async let a = model.save(photoID: UUID(), fileURL: url, placement: .identity, mask: .circle)
        async let b = model.save(photoID: UUID(), fileURL: url, placement: .identity, mask: .circle)
        let results = await [a, b]
        #expect(results.compactMap { $0 }.count == 1)
        #expect(model.cutouts.count == 1)

        #expect(!(await model.delete(UUID())))
        #expect(model.problem == LocalizedStringKey("This cut-out is no longer available."))
        _ = await model.save(photoID: UUID(), fileURL: url, placement: .identity, mask: .square)
        #expect(model.problem == nil)
    }

    @Test("New texts are translated")
    func strings() throws {
        let italian = try #require(Bundle.main.path(forResource: "it", ofType: "lproj").flatMap(Bundle.init(path:)))
        #expect(L10n.string("Delete this cut-out?", bundle: italian) == "Eliminare questo ritaglio?")
        #expect(L10n.string("The cut-out could not be deleted.", bundle: italian) == "Non è stato possibile eliminare il ritaglio.")
    }
}
