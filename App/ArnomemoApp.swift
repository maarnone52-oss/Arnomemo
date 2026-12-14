import SwiftUI
import ArnomemoDiagnostics

/// Entry point of ARNOMEMO for iOS, iPadOS and macOS.
///
/// The app is fully offline: no networking, analytics, AI/ML or backend.
/// See `Documentation/ARCHITECTURE.md` for the permanent constraints.
@main
struct ArnomemoApp: App {
    /// App-level state, owned above the shell (survives iPad layout changes).
    @State private var photoImport = PhotoImportModel(library: FilePhotoLibrary(folder: FilePhotoLibrary.defaultFolder), logger: OSLogEventLogger())
    @State private var cutouts = CutoutLibraryModel(store: FileCutoutStore(folder: FileCutoutStore.defaultFolder), logger: OSLogEventLogger())

    init() {
        OSLogEventLogger().log(LogEvent(
            level: .notice,
            category: .app,
            name: "app.launched",
            metadata: ["version": .public(AppInfo.current.versionDescription)]
        ))
    }

    var body: some Scene {
        WindowGroup {
            let options = LaunchOptions()
            if options.showsComponentGallery {
                ComponentGallery(startsAtBottom: options.galleryStartsAtBottom)
            } else {
                AppShell(startSection: options.startSection)
                    .environment(photoImport)
                    .environment(cutouts)
                    .task {
                        await cutouts.load()
                        await photoImport.loadSavedPhotos()
                        #if DEBUG
                        if options.loadsSamplePhotos, photoImport.photos.isEmpty {
                            await photoImport.importPhotos(SamplePhotos.make())
                        }
                        #endif
                    }
                    #if os(macOS)
                    .frame(minWidth: ArnoLayout.macMinimumWindow.width, minHeight: ArnoLayout.macMinimumWindow.height)
                    #endif
            }
        }
        #if os(macOS)
        .defaultSize(width: 960, height: 640)
        .windowResizability(.contentMinSize)
        #endif
    }
}
