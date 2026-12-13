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
            if LaunchOptions().showsComponentGallery {
                ComponentGallery(startsAtBottom: LaunchOptions().galleryStartsAtBottom)
            } else {
                DevelopmentScreen(info: .current)
            }
        }
        #if os(macOS)
        .defaultSize(width: 720, height: 560)
        .windowResizability(.contentMinSize)
        #endif
    }
}
