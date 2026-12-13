import SwiftUI
import ArnomemoDiagnostics

/// Entry point of ARNOMEMO for iOS, iPadOS and macOS.
///
/// The app is fully offline: no networking, analytics, AI/ML or backend.
/// See `Documentation/ARCHITECTURE.md` for the permanent constraints.
@main
struct ArnomemoApp: App {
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
