import CryptoKit
import Foundation
import ImageIO
import ArnomemoPhotos

/// Removes the GPS location from a photo before it is saved (owner decision,
/// 2026-12-13). Tries a lossless copy first; if the format does not support
/// it, re-writes the image without the GPS block. The result is always
/// checked, so a photo with a location is never stored.
enum PhotoSanitizer {
    static func removingLocation(from data: Data) throws(PhotoImportError) -> Data {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let type = CGImageSourceGetType(source)
        else { throw .unreadable }
        guard hasLocation(source) else { return data }

        if let copied = losslessCopyWithoutGPS(source, type: type), !hasLocation(data: copied) {
            return copied
        }
        if let rewritten = rewriteWithoutGPS(source, type: type), !hasLocation(data: rewritten) {
            return rewritten
        }
        throw .unreadable
    }

    static func hasLocation(data: Data) -> Bool {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return false }
        return hasLocation(source)
    }

    private static func hasLocation(_ source: CGImageSource) -> Bool {
        (0..<CGImageSourceGetCount(source)).contains { index in
            let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any]
            return properties?[kCGImagePropertyGPSDictionary] != nil
        }
    }

    private static func losslessCopyWithoutGPS(_ source: CGImageSource, type: CFString) -> Data? {
        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(output, type, CGImageSourceGetCount(source), nil) else { return nil }
        let options: [CFString: Any] = [kCGImageMetadataShouldExcludeGPS: true]
        guard CGImageDestinationCopyImageSource(destination, source, options as CFDictionary, nil) else { return nil }
        return output as Data
    }

    private static func rewriteWithoutGPS(_ source: CGImageSource, type: CFString) -> Data? {
        let count = CGImageSourceGetCount(source)
        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(output, type, count, nil) else { return nil }
        for index in 0..<count {
            guard let image = CGImageSourceCreateImageAtIndex(source, index, nil) else { return nil }
            var properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any] ?? [:]
            properties[kCGImagePropertyGPSDictionary] = nil
            properties[kCGImageDestinationLossyCompressionQuality] = 0.95
            CGImageDestinationAddImage(destination, image, properties as CFDictionary)
        }
        return CGImageDestinationFinalize(destination) ? output as Data : nil
    }
}

/// SHA-256 of the saved bytes (hex), to refuse the same photo twice.
enum PhotoHasher {
    static func hash(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
}
