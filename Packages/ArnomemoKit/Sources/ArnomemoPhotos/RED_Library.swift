import Foundation
import ArnomemoDiagnostics
// RED skeleton: signatures only, behaviour intentionally wrong.
public struct PhotoID: Hashable, Codable, Sendable { public let rawValue: UUID; public init(_ rawValue: UUID = UUID()) { self.rawValue = rawValue } }
public struct StoredPhoto: Hashable, Codable, Sendable, Identifiable {
    public let id: PhotoID; public let format: PhotoFormat; public let pixelWidth: Int; public let pixelHeight: Int
    public let byteCount: Int; public let addedAt: Date; public let contentHash: String
    public init(id: PhotoID, format: PhotoFormat, pixelWidth: Int, pixelHeight: Int, byteCount: Int, addedAt: Date, contentHash: String) {
        self.id = id; self.format = format; self.pixelWidth = pixelWidth; self.pixelHeight = pixelHeight; self.byteCount = byteCount; self.addedAt = addedAt; self.contentHash = contentHash }
    public static func fileName(for id: PhotoID, format: PhotoFormat) -> String { "" }
}
extension PhotoFormat: Codable {}
public struct NewPhoto: Sendable { public let data: Data; public let format: PhotoFormat; public let pixelWidth: Int; public let pixelHeight: Int; public let contentHash: String
    public init(data: Data, format: PhotoFormat, pixelWidth: Int, pixelHeight: Int, contentHash: String) { self.data = data; self.format = format; self.pixelWidth = pixelWidth; self.pixelHeight = pixelHeight; self.contentHash = contentHash } }
public enum PhotoLibraryError: Error, Equatable, Sendable, CaseIterable, CodedError { case notFound, storageUnavailable, corrupted, duplicate
    public var code: ErrorCode { ErrorCode(domain: "", number: 0) } }
public protocol PhotoLibrary: Sendable {
    func add(_ photo: NewPhoto) async throws(PhotoLibraryError) -> StoredPhoto
    func all() async throws(PhotoLibraryError) -> [StoredPhoto]
    func data(for id: PhotoID) async throws(PhotoLibraryError) -> Data
    func delete(_ id: PhotoID) async throws(PhotoLibraryError)
}
