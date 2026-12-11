import Foundation

/// Static identity of the app shown on the development screen.
///
/// Values come from the bundle when available, with safe fallbacks so the
/// type stays deterministic in tests and SwiftUI previews.
struct AppInfo: Equatable, Sendable {
    let name: String
    let subtitle: String
    let version: String
    let build: String
    let milestone: Milestone
    let promptCode: String

    static let appName = "ARNOMEMO"
    static let appSubtitle = "Animated photo memories, made on your device"
    static let fallbackVersion = "0.1.0"
    static let fallbackBuild = "1"

    /// The milestone and prompt this build was produced for.
    static let currentPromptCode = "M00-P02"

    /// Info for the running app, read from `Bundle.main`.
    static var current: AppInfo {
        make(infoDictionary: Bundle.main.infoDictionary)
    }

    /// Builds an `AppInfo` from an Info.plist dictionary (injectable for tests).
    static func make(infoDictionary: [String: Any]?) -> AppInfo {
        let version = (infoDictionary?["CFBundleShortVersionString"] as? String)
            .flatMap { $0.isEmpty ? nil : $0 } ?? fallbackVersion
        let build = (infoDictionary?["CFBundleVersion"] as? String)
            .flatMap { $0.isEmpty ? nil : $0 } ?? fallbackBuild
        return AppInfo(
            name: appName,
            subtitle: appSubtitle,
            version: version,
            build: build,
            milestone: Roadmap.current,
            promptCode: currentPromptCode
        )
    }

    /// Human-readable version, e.g. "0.1.0 (1)".
    var versionDescription: String { "\(version) (\(build))" }
}
