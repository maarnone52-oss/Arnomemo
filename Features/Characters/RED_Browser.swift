import CoreGraphics
import Foundation
import ArnomemoPhotos
// RED skeleton: signatures only, behaviour intentionally wrong.
extension PhotoImportModel {
    var newestFirst: [ImportedPhoto] { photos }
    func largeImage(for id: PhotoID) async -> CGImage? { nil }
}
struct PhotoDetails {
    let dimensions = "", megapixels = "", formatName = "", dateAdded = ""
    init(photo: ImportedPhoto, locale: Locale, timeZone: TimeZone) {}
    static func name(of format: PhotoFormat) -> String { "" }
}
extension LaunchOptions { var opensFirstPhoto: Bool { false } }
