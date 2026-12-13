import SwiftUI

/// Main action: yellow, full width, rounded.
struct PrimaryButtonStyle: ButtonStyle {
    static let minimumHeight: CGFloat = 52

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(ArnoFont.headline)
            .foregroundStyle(ArnoColor.inkOnLight.color)
            .multilineTextAlignment(.center)
            .padding(.horizontal, ArnoSpacing.l)
            .padding(.vertical, ArnoSpacing.m)
            .frame(maxWidth: .infinity, minHeight: Self.minimumHeight)
            .background(ArnoColor.accent.color, in: RoundedRectangle(cornerRadius: ArnoRadius.card, style: .continuous))
            .opacity(configuration.isPressed ? 0.8 : 1)
            .contentShape(Rectangle())
    }
}

/// Destructive action: red text, no fill (asks for attention, not emphasis).
struct DestructiveButtonStyle: ButtonStyle {
    static let minimumHeight: CGFloat = 48

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(ArnoFont.headline)
            .foregroundStyle(ArnoColor.danger.color)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: Self.minimumHeight)
            .opacity(configuration.isPressed ? 0.6 : 1)
            .contentShape(Rectangle())
    }
}

/// Secondary action: yellow text, no fill.
struct SecondaryButtonStyle: ButtonStyle {
    static let minimumHeight: CGFloat = 48

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(ArnoFont.headline)
            .foregroundStyle(ArnoColor.accent.color)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: Self.minimumHeight)
            .opacity(configuration.isPressed ? 0.6 : 1)
            .contentShape(Rectangle())
    }
}

/// Round yellow icon button (e.g. "+" to add). An accessibility label is
/// required because the button shows only a symbol.
struct CircleIconButton: View {
    /// Diameter at the default text size; it grows with Dynamic Type so the
    /// symbol never overflows the circle.
    static let diameter: CGFloat = 44
    @ScaledMetric(relativeTo: .headline) private var scaledDiameter: CGFloat = CircleIconButton.diameter

    let systemImage: String
    let accessibilityLabel: LocalizedStringKey
    let action: () -> Void

    init(systemImage: String, accessibilityLabel: LocalizedStringKey, action: @escaping () -> Void) {
        self.systemImage = systemImage
        self.accessibilityLabel = accessibilityLabel
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(ArnoFont.headline)
                .foregroundStyle(ArnoColor.inkOnLight.color)
                .frame(width: max(Self.diameter, scaledDiameter), height: max(Self.diameter, scaledDiameter))
                .background(ArnoColor.accent.color, in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(accessibilityLabel))
    }
}
