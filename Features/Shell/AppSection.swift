import SwiftUI

/// The four top-level sections approved in the navigation preview.
enum AppSection: String, CaseIterable, Identifiable, Hashable {
    case reminders, characters, animations, settings

    static let `default`: AppSection = .reminders

    /// Stable identifier (scene storage, launch argument).
    var id: String { rawValue }

    init?(id: String) { self.init(rawValue: id) }

    /// Section for a value saved earlier; unknown values (e.g. a section that
    /// no longer exists) fall back to the default.
    init(storedID: String) { self = AppSection(id: storedID) ?? .default }

    var title: LocalizedStringKey {
        switch self {
        case .reminders: return LocalizedStringKey("Reminders")
        case .characters: return LocalizedStringKey("Characters")
        case .animations: return LocalizedStringKey("Animations")
        case .settings: return LocalizedStringKey("Settings")
        }
    }

    /// SF Symbol shown in the tab bar and sidebar.
    var systemImage: String {
        switch self {
        case .reminders: return "alarm"
        case .characters: return "person.crop.square"
        case .animations: return "play.rectangle"
        case .settings: return "gearshape"
        }
    }
}

/// Width class as the shell sees it (UIKit's size class is not on macOS).
enum ShellSizeClass { case compact, regular }

/// Kind of device the shell runs on.
enum ShellDevice { case phone, pad, mac }

/// Decides between the tab bar and the sidebar.
/// iPhones always use tabs (Plus/Max models report a regular width in
/// landscape, but should not flip layout); iPads use the sidebar when wide
/// and tabs in narrow Split View / Slide Over; the Mac always uses the sidebar.
/// Rule for later milestones: keep navigation and editor state in models
/// owned above the shell, because an iPad width change rebuilds the layout.
enum ShellLayout {
    enum Style: Equatable { case tabs, sidebar }

    static func style(sizeClass: ShellSizeClass?, device: ShellDevice) -> Style {
        switch device {
        case .mac: return .sidebar
        case .phone: return .tabs
        case .pad: return sizeClass == .regular ? .sidebar : .tabs
        }
    }
}

extension LaunchOptions {
    /// Parses `-ArnoSection <id>`; unknown ids give `nil`.
    static func section(in arguments: [String]) -> AppSection? {
        guard let index = arguments.firstIndex(of: "-ArnoSection"), index + 1 < arguments.count else { return nil }
        return AppSection(id: arguments[index + 1])
    }
}
