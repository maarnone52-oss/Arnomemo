import SwiftUI
// RED skeleton: signatures only, values intentionally wrong.
enum ArnoAccessibility {
    static let minimumTapTarget: CGFloat = 0
    static func animation(_ animation: Animation, reduceMotion: Bool) -> Animation? { nil }
}
struct PrimaryButtonStyle: ButtonStyle { static let minimumHeight: CGFloat = 0; func makeBody(configuration: Configuration) -> some View { configuration.label } }
struct DestructiveButtonStyle: ButtonStyle { static let minimumHeight: CGFloat = 0; func makeBody(configuration: Configuration) -> some View { configuration.label } }
struct CircleIconButton: View { static let diameter: CGFloat = 0; var body: some View { EmptyView() } }
struct ArnoChip: View { static let minimumHeight: CGFloat = 0; static func traits(isSelected: Bool) -> AccessibilityTraits { [] }; var body: some View { EmptyView() } }
struct ArnoComponentColors { struct Pair { let name: String; let foreground: ArnoColor; let background: ArnoColor }; static let pairs: [Pair] = [] }
struct LaunchOptions { let showsComponentGallery: Bool; init(arguments: [String]) { showsComponentGallery = false } }
struct PhotoFrame { static let defaultTilt: Double = 99; static let borderRatio: Double = 0 }
struct ComponentGallery: View { var body: some View { EmptyView() } }
struct ArnoRow<Leading: View, Trailing: View>: View {
    init(title: LocalizedStringKey, subtitle: LocalizedStringKey?, @ViewBuilder leading: () -> Leading, @ViewBuilder trailing: () -> Trailing) {}
    var body: some View { EmptyView() }
}
struct InlineError: View { init(_ text: LocalizedStringKey) {}; var body: some View { EmptyView() } }
struct SectionLabel: View { init(_ text: LocalizedStringKey) {}; var body: some View { EmptyView() } }
