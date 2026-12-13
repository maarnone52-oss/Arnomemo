import Foundation
import ImageIO
import ArnomemoPhotos

/// Reads a picked photo's type and pixel size with ImageIO, without decoding
/// the whole image. Runs on the device; nothing leaves it.
enum PhotoMetadataReader {
    static func candidate(from data: Data) throws(PhotoImportError) -> PhotoCandidate {
        guard !data.isEmpty,
              let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetCount(source) > 0,
              let type = CGImageSourceGetType(source) as String?,
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int,
              let height = properties[kCGImagePropertyPixelHeight] as? Int
        else { throw .unreadable }
        return PhotoCandidate(byteCount: data.count, typeIdentifier: type, pixelWidth: width, pixelHeight: height)
    }

    /// A downscaled, correctly oriented preview, made without decoding the
    /// full-resolution image.
    static func thumbnail(from data: Data, maxPixelSize: Int) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }
}
