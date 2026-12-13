import ArnomemoDiagnostics
import ArnomemoDomain
// RED skeleton: signatures only, behaviour intentionally wrong.
public enum PhotosModule { public static let descriptor = ModuleDescriptor(name: "", dependencies: []) }
public enum PhotoFormat: String, Sendable, CaseIterable { case jpeg, heic, png }
public struct PhotoCandidate: Hashable, Sendable {
    public let byteCount: Int; public let typeIdentifier: String; public let pixelWidth: Int; public let pixelHeight: Int
    public init(byteCount: Int, typeIdentifier: String, pixelWidth: Int, pixelHeight: Int) {
        self.byteCount = byteCount; self.typeIdentifier = typeIdentifier; self.pixelWidth = pixelWidth; self.pixelHeight = pixelHeight }
}
public enum PhotoImportError: Error, Equatable, Sendable, CaseIterable, CodedError {
    case unsupportedFormat, fileTooLarge, imageTooSmall, imageTooLarge, unreadable
    public var code: ErrorCode { ErrorCode(domain: "", number: 0) }
}
public struct PhotoImportPolicy: Sendable {
    public static let standard = PhotoImportPolicy()
    public func validate(_ candidate: PhotoCandidate) throws(PhotoImportError) -> PhotoFormat { .jpeg }
}
