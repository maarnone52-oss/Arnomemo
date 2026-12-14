import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers
import ArnomemoCharacters

/// Cuts a texture out of a photo with Core Graphics, exactly as the editor
/// shows it: the photo drawn through the cut-out plan, clipped by the mask
/// (soft edges), transparent outside (also where the photo does not reach
/// at zoom < 1). Output is sRGB with alpha: very saturated Display P3
/// colours are slightly clipped (accepted).
enum TextureExtractor {
    /// Renders `source` (upright) through `plan`. `plan` must have been made
    /// with `source`'s pixel size.
    static func render(source: CGImage, plan: CutoutPlan) -> CGImage? {
        let width = plan.outputWidth, height = plan.outputHeight
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                      bytesPerRow: 0, space: space,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let mask = maskImage(plan)
        else { return nil }
        context.interpolationQuality = .high
        // 1. Clip by the mask (in Core Graphics' own space the mask's first
        //    row is the top of the output).
        context.clip(to: CGRect(x: 0, y: 0, width: width, height: height), mask: mask)
        // 2. Work in output pixels with a top-left origin, like the plan.
        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: 1, y: -1)
        // 3. Photo pixels → output pixels: the inverse of the plan's mapping.
        let origin = plan.photoPoint(outputX: 0, outputY: 0)
        let stepX = plan.photoPoint(outputX: 1, outputY: 0)
        let stepY = plan.photoPoint(outputX: 0, outputY: 1)
        let outputToPhoto = CGAffineTransform(a: stepX.x - origin.x, b: stepX.y - origin.y,
                                              c: stepY.x - origin.x, d: stepY.y - origin.y,
                                              tx: origin.x, ty: origin.y)
        context.concatenate(outputToPhoto.inverted())
        // 4. Draw the photo upright in its own top-left pixel space.
        context.translateBy(x: 0, y: CGFloat(source.height))
        context.scaleBy(x: 1, y: -1)
        context.draw(source, in: CGRect(x: 0, y: 0, width: source.width, height: source.height))
        return context.makeImage()
    }

    /// PNG with alpha and no metadata at all.
    static func pngData(_ image: CGImage) -> Data? {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil)
        else { return nil }
        CGImageDestinationAddImage(destination, image, nil)
        return CGImageDestinationFinalize(destination) ? data as Data : nil
    }

    /// Decodes the photo upright from its file — no larger than the cut-out
    /// needs (never larger than the file, at least 256 px) — and renders it.
    static func extract(fileURL: URL, placement: PhotoPlacement, mask: MaskShape,
                        textureSide: Int = CutoutPlan.defaultTextureSide) -> CGImage? {
        guard let size = uprightSize(of: fileURL),
              let full = try? CutoutPlan(photoSize: size, placement: placement, mask: mask, textureSide: textureSide)
        else { return nil }
        let decodeSide = decodeSide(longest: max(size.width, size.height),
                                    outputPixelsPerPhotoPixel: full.outputPixelsPerPhotoPixel)
        guard let source = PhotoMetadataReader.thumbnail(at: fileURL, maxPixelSize: decodeSide),
              let plan = try? CutoutPlan(photoSize: EditorSize(width: Double(source.width), height: Double(source.height)),
                                         placement: placement, mask: mask, textureSide: textureSide)
        else { return nil }
        return render(source: source, plan: plan)
    }

    /// Largest side ever decoded for a cut-out (≈ 64 MB of pixels), even for
    /// huge photos at high zoom; the output is only 512 px anyway.
    static let maximumDecodeSide = 4096

    /// Side to decode: a little more than one photo pixel per output pixel,
    /// at least 256 px, never more than the file or `maximumDecodeSide`.
    static func decodeSide(longest: Double, outputPixelsPerPhotoPixel: Double) -> Int {
        let wanted = (longest * min(1, outputPixelsPerPhotoPixel * 1.25)).rounded(.up)
        return Int(min(longest, Double(maximumDecodeSide), max(256, wanted)))
    }

    private static func uprightSize(of url: URL) -> EditorSize? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let props = CGImageSourceCopyPropertiesAtIndex(source, CGImageSourceGetPrimaryImageIndex(source), nil)
                as? [CFString: Any],
              let width = props[kCGImagePropertyPixelWidth] as? Double,
              let height = props[kCGImagePropertyPixelHeight] as? Double
        else { return nil }
        let orientation = props[kCGImagePropertyOrientation] as? Int ?? 1
        return orientation >= 5 ? EditorSize(width: height, height: width) : EditorSize(width: width, height: height)
    }

    private static func maskImage(_ plan: CutoutPlan) -> CGImage? {
        let bytes = Data(plan.alphaMask())
        guard let provider = CGDataProvider(data: bytes as CFData) else { return nil }
        return CGImage(width: plan.outputWidth, height: plan.outputHeight, bitsPerComponent: 8, bitsPerPixel: 8,
                       bytesPerRow: plan.outputWidth, space: CGColorSpaceCreateDeviceGray(),
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.none.rawValue),
                       provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    }
}
