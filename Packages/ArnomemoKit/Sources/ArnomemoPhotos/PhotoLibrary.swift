import Foundation
import ArnomemoDiagnostics

extension PhotoFormat: Codable {
    /// File extension used when the photo is stored.
    public var fileExtension: String {
        switch self {
        case .jpeg: return "jpg"
        case .heic: return "heic"
        case .heif: return "heif"
        case .png: return "png"
        }
    }
}

/// Identifies a stored photo.
public struct PhotoID: Hashable, Codable, Sendable {
    public let rawValue: UUID
    public init(_ rawValue: UUID = UUID()) { self.rawValue = rawValue }
}

/// What the library knows about a saved photo. Never contains image bytes or
/// location data (photos are stored without GPS).
public struct StoredPhoto: Hashable, Codable, Sendable, Identifiable {
    public let id: PhotoID
    public let format: PhotoFormat
    /// Upright size (EXIF orientation applied).
    public let pixelWidth: Int
    public let pixelHeight: Int
    public let byteCount: Int
    public let addedAt: Date
    /// SHA-256 of the saved bytes, hex; used to refuse duplicates.
    public let contentHash: String

    public init(id: PhotoID, format: PhotoFormat, pixelWidth: Int, pixelHeight: Int,
                byteCount: Int, addedAt: Date, contentHash: String) {
        self.id = id
        self.format = format
        self.pixelWidth = pixelWidth
        self.pixelHeight = pixelHeight
        self.byteCount = byteCount
        self.addedAt = addedAt
        self.contentHash = contentHash
    }

    /// `<uuid>.<ext>`, e.g. `…0007.jpg`.
    public static func fileName(for id: PhotoID, format: PhotoFormat) -> String {
        "\(id.rawValue.uuidString).\(format.fileExtension)"
    }
}

/// A photo ready to be saved: already checked, already without GPS.
public struct NewPhoto: Sendable {
    public let data: Data
    public let format: PhotoFormat
    public let pixelWidth: Int
    public let pixelHeight: Int
    public let contentHash: String

    public init(data: Data, format: PhotoFormat, pixelWidth: Int, pixelHeight: Int, contentHash: String) {
        self.data = data
        self.format = format
        self.pixelWidth = pixelWidth
        self.pixelHeight = pixelHeight
        self.contentHash = contentHash
    }
}

public enum PhotoLibraryError: Error, Equatable, Sendable, CaseIterable, CodedError {
    case notFound
    case storageUnavailable
    case corrupted
    case duplicate
    /// Not enough free space on the device to save the photo safely.
    case notEnoughSpace

    public var code: ErrorCode {
        switch self {
        case .notFound: return ErrorCode(domain: "PHL", number: 1)
        case .storageUnavailable: return ErrorCode(domain: "PHL", number: 2)
        case .corrupted: return ErrorCode(domain: "PHL", number: 3)
        case .duplicate: return ErrorCode(domain: "PHL", number: 4)
        case .notEnoughSpace: return ErrorCode(domain: "PHL", number: 5)
        }
    }
}

/// Photos saved on this device. The real implementation lives in the app's
/// Platform layer (files in the app container) and must pass
/// `PhotoLibraryContract`.
///
/// Contract: `add` returns a new id and refuses a photo whose `contentHash`
/// is already stored (`.duplicate`); `all` lists photos oldest first;
/// `data(for:)` returns the saved bytes; `data(for:)` and `delete` throw
/// `.notFound` for unknown ids.
public protocol PhotoLibrary: Sendable {
    func add(_ photo: NewPhoto) async throws(PhotoLibraryError) -> StoredPhoto
    func all() async throws(PhotoLibraryError) -> [StoredPhoto]
    func data(for id: PhotoID) async throws(PhotoLibraryError) -> Data
    func delete(_ id: PhotoID) async throws(PhotoLibraryError)
}
