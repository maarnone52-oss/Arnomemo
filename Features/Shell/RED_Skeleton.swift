import SwiftUI
// RED skeleton: signatures only, behaviour intentionally wrong.
enum AppSection: String, CaseIterable, Identifiable {
    case settings, animations, characters, reminders
    var id: String { "" }
    var systemImage: String { "" }
    init?(id: String) { return nil }
    static let `default` = AppSection.settings
}
enum ShellLayout { enum Style: Equatable { case tabs, sidebar }
    static func style(horizontalSizeClass: UserInterfaceSizeClass?, isMac: Bool) -> Style { .tabs } }
extension LaunchOptions { var startSection: AppSection? { nil } }
struct AppShell: View { let startSection: AppSection?; var body: some View { EmptyView() } }
struct SectionScreen: View { let section: AppSection; var body: some View { EmptyView() } }
