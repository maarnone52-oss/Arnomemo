import Foundation
import SwiftUI
import ArnomemoPhotos
// RED skeleton: signatures only, behaviour intentionally wrong.
protocol PhotoFileLocating: Sendable { func fileURL(for id: PhotoID) async -> URL? }
extension FilePhotoLibrary: PhotoFileLocating {
    init(folder: URL, freeSpace: @escaping @Sendable () -> Int64?) { self.init(folder: folder) }
    func fileURL(for id: PhotoID) async -> URL? { nil }
}
struct PhotoRejectionGroup: Identifiable { let id = UUID(); let code: String; let message: LocalizedStringKey; let count: Int }
extension PhotoImportModel { var rejectionGroups: [PhotoRejectionGroup] { [] } }
extension PhotoLibraryError { static var notEnoughSpace: PhotoLibraryError { .storageUnavailable } }
