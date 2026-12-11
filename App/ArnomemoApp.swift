import SwiftUI

/// Entry point of ARNOMEMO for iOS, iPadOS and macOS.
///
/// The app is fully offline: no networking, analytics, AI/ML or backend.
/// See `Documentation/ARCHITECTURE.md` for the permanent constraints.
@main
struct ArnomemoApp: App {
    var body: some Scene {
        WindowGroup {
            DevelopmentScreen(info: .current)
        }
        #if os(macOS)
        .defaultSize(width: 720, height: 560)
        .windowResizability(.contentMinSize)
        #endif
    }
}
