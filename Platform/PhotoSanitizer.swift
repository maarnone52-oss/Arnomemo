import CryptoKit
import Foundation
import ImageIO
import ArnomemoPhotos

/// Removes location data from a photo before it is saved (owner decision,
/// 2026-12-13: photos are stored without location).
///
/// Location can live in three places: the EXIF GPS block, XMP (`exif:GPS*`)
/// and IPTC location fields (city, state, country, sub-location). All are
/// removed. The lossless copy is tried first; if the format does not allow
/// it, the image is re-written. The result is always re-checked: a photo
/// whose location cannot be removed is refused (`PHO-006`), never stored.
enum PhotoSanitizer {
    static func removingLocation(from data: Data) throws(PhotoImportError) -> Data {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let type = CGImageSourceGetType(source)
        else { throw .unreadable }
        guard hasLocation(source) else { return data }

        if let copied = losslessCopy(source, type: type), !hasLocation(data: copied) {
            return copied
        }
        if let rewritten = rewrite(source, type: type), !hasLocation(data: rewritten) {
            return rewritten
        }
        throw .locationNotRemovable
    }

    static func hasLocation(data: Data) -> Bool {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return false }
        return hasLocation(source)
    }

    // MARK: Detection

    /// IPTC dictionary keys that describe a place.
    /// (Computed: `CFString` arrays are not `Sendable` in Swift 6.)
    private static var iptcLocationKeys: [CFString] {
        [kCGImagePropertyIPTCCity, kCGImagePropertyIPTCProvinceState, kCGImagePropertyIPTCSubLocation,
         kCGImagePropertyIPTCCountryPrimaryLocationName, kCGImagePropertyIPTCCountryPrimaryLocationCode]
    }

    /// XMP paths that describe a place (besides every `exif:GPS…` tag).
    private static let xmpLocationPaths: Set<String> = [
        "photoshop:City", "photoshop:State", "photoshop:Country",
        "Iptc4xmpCore:Location", "Iptc4xmpCore:CountryCode",
        "Iptc4xmpExt:LocationCreated", "Iptc4xmpExt:LocationShown",
    ]

    private static func hasLocation(_ source: CGImageSource) -> Bool {
        (0..<CGImageSourceGetCount(source)).contains { index in
            let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any] ?? [:]
            if properties[kCGImagePropertyGPSDictionary] != nil { return true }
            if let iptc = properties[kCGImagePropertyIPTCDictionary] as? [CFString: Any],
               iptcLocationKeys.contains(where: { iptc[$0] != nil }) { return true }
            if let metadata = CGImageSourceCopyMetadataAtIndex(source, index, nil),
               !locationPaths(in: metadata).isEmpty { return true }
            return false
        }
    }

    /// Top-level XMP paths that hold location data.
    private static func locationPaths(in metadata: CGImageMetadata) -> [String] {
        var paths: [String] = []
        CGImageMetadataEnumerateTagsUsingBlock(metadata, nil, nil) { path, _ in
            let name = path as String
            if name.hasPrefix("exif:GPS") || xmpLocationPaths.contains(name) { paths.append(name) }
            return true
        }
        return paths
    }

    /// The image's XMP without location tags.
    private static func cleanedMetadata(_ source: CGImageSource, index: Int) -> CGImageMetadata {
        guard let original = CGImageSourceCopyMetadataAtIndex(source, index, nil),
              let mutable = CGImageMetadataCreateMutableCopy(original)
        else { return CGImageMetadataCreateMutable() }
        for path in locationPaths(in: original) {
            CGImageMetadataRemoveTagWithPath(mutable, nil, path as CFString)
        }
        return mutable
    }

    // MARK: Removal

    private static func losslessCopy(_ source: CGImageSource, type: CFString) -> Data? {
        guard CGImageSourceGetCount(source) == 1 else { return nil }
        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(output, type, 1, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageMetadataShouldExcludeGPS: true,
            kCGImageDestinationMetadata: cleanedMetadata(source, index: 0),
            kCGImageDestinationMergeMetadata: false,
        ]
        guard CGImageDestinationCopyImageSource(destination, source, options as CFDictionary, nil) else { return nil }
        return output as Data
    }

    private static func rewrite(_ source: CGImageSource, type: CFString) -> Data? {
        let count = CGImageSourceGetCount(source)
        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(output, type, count, nil) else { return nil }
        for index in 0..<count {
            guard let image = CGImageSourceCreateImageAtIndex(source, index, nil) else { return nil }
            var properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any] ?? [:]
            properties[kCGImagePropertyGPSDictionary] = nil
            if var iptc = properties[kCGImagePropertyIPTCDictionary] as? [CFString: Any] {
                for key in iptcLocationKeys { iptc[key] = nil }
                properties[kCGImagePropertyIPTCDictionary] = iptc
            }
            properties[kCGImageDestinationLossyCompressionQuality] = 0.95
            // Writes the cleaned XMP; the properties carry orientation etc.
            CGImageDestinationAddImageAndMetadata(destination, image, cleanedMetadata(source, index: index),
                                                  properties as CFDictionary)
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
