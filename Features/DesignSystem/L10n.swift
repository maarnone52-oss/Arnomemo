import Foundation

/// Looks up a translated string for a key that is only known at run time
/// (for example a milestone title). For literal text in views use
/// `Text("…")` / `LocalizedStringKey`, which SwiftUI localizes directly.
/// Strings live in `Resources/Localizable.xcstrings` (English source, Italian).
enum L10n {
    static func string(_ key: String, bundle: Bundle = .main) -> String {
        bundle.localizedString(forKey: key, value: key, table: nil)
    }
}
