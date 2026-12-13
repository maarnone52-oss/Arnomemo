import ArnomemoDiagnostics
import ArnomemoDomain

public enum PhotosModule {
    public static let descriptor = ModuleDescriptor(name: "Photos", dependencies: ["Diagnostics", "Domain"])
}

/// Image formats ARNOMEMO accepts. Identified by Uniform Type Identifier
/// strings so this module stays Foundation-only (and Linux-testable).
/// Deliberately not accepted: RAW/ProRAW, WebP, GIF, TIFF, PDF.
public enum PhotoFormat: String, Sendable, CaseIterable {
    case jpeg = "public.jpeg"
    case heic = "public.heic"
    case heif = "public.heif"
    case png = "public.png"
}

/// What the app learned about a picked file before keeping it: size on disk,
/// type and pixel dimensions. Never contains image data or a location.
public struct PhotoCandidate: Hashable, Sendable {
    public let byteCount: Int
    public let typeIdentifier: String
    public let pixelWidth: Int
    public let pixelHeight: Int

    public init(byteCount: Int, typeIdentifier: String, pixelWidth: Int, pixelHeight: Int) {
        self.byteCount = byteCount
        self.typeIdentifier = typeIdentifier
        self.pixelWidth = pixelWidth
        self.pixelHeight = pixelHeight
    }
}

/// Why a photo was not imported. Codes appear in logs and later in support
/// screens; never renumber them.
public enum PhotoImportError: Error, Equatable, Sendable, CaseIterable, CodedError {
    case unsupportedFormat
    case fileTooLarge
    case imageTooSmall
    case imageTooLarge
    case unreadable
    /// The photo carries location data that could not be removed; it is
    /// refused rather than stored with a location (owner decision).
    case locationNotRemovable

    public var code: ErrorCode {
        switch self {
        case .unsupportedFormat: return ErrorCode(domain: "PHO", number: 1)
        case .fileTooLarge: return ErrorCode(domain: "PHO", number: 2)
        case .imageTooSmall: return ErrorCode(domain: "PHO", number: 3)
        case .imageTooLarge: return ErrorCode(domain: "PHO", number: 4)
        case .unreadable: return ErrorCode(domain: "PHO", number: 5)
        case .locationNotRemovable: return ErrorCode(domain: "PHO", number: 6)
        }
    }
}

/// Limits for imported photos.
public struct PhotoImportPolicy: Sendable {
    public let maximumBytes: Int
    public let minimumSide: Int
    public let maximumSide: Int

    public init(maximumBytes: Int, minimumSide: Int, maximumSide: Int) {
        self.maximumBytes = maximumBytes
        self.minimumSide = minimumSide
        self.maximumSide = maximumSide
    }

    /// JPEG/HEIC/HEIF/PNG, at most 50 MB, each side 64…12 000 px.
    public static let standard = PhotoImportPolicy(maximumBytes: 50 * 1024 * 1024, minimumSide: 64, maximumSide: 12_000)

    /// Returns the photo's format or the first rule it breaks
    /// (format, then file size, then dimensions).
    public func validate(_ candidate: PhotoCandidate) throws(PhotoImportError) -> PhotoFormat {
        guard let format = PhotoFormat(rawValue: candidate.typeIdentifier) else { throw .unsupportedFormat }
        guard candidate.byteCount <= maximumBytes else { throw .fileTooLarge }
        let shortSide = min(candidate.pixelWidth, candidate.pixelHeight)
        let longSide = max(candidate.pixelWidth, candidate.pixelHeight)
        guard shortSide >= minimumSide else { throw .imageTooSmall }
        guard longSide <= maximumSide else { throw .imageTooLarge }
        return format
    }
}
