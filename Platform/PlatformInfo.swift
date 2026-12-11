import Foundation

/// Small platform abstraction so features avoid scattering `#if os(...)`.
enum PlatformInfo {
    enum Kind: String, Sendable {
        case iOS
        case macOS
    }

    static var kind: Kind {
        #if os(macOS)
        return .macOS
        #else
        return .iOS
        #endif
    }

    /// Name shown in the UI. iPad reports as part of the iOS family.
    static var displayName: String {
        switch kind {
        case .iOS: return "iPhone & iPad"
        case .macOS: return "Mac"
        }
    }
}
