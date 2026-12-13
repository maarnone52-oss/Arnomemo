import SwiftUI

/// Selectable capsule (e.g. an animation or a character in a form).
struct ArnoChip: View {
    static let minimumHeight: CGFloat = 44

    let title: LocalizedStringKey
    let isSelected: Bool
    let action: () -> Void

    init(_ title: LocalizedStringKey, isSelected: Bool, action: @escaping () -> Void) {
        self.title = title
        self.isSelected = isSelected
        self.action = action
    }

    static func traits(isSelected: Bool) -> AccessibilityTraits {
        isSelected ? [.isButton, .isSelected] : [.isButton]
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(ArnoFont.headline)
                .foregroundStyle((isSelected ? ArnoColor.inkOnLight : ArnoColor.textPrimary).color)
                .padding(.horizontal, ArnoSpacing.l)
                .frame(minHeight: Self.minimumHeight)
                .background((isSelected ? ArnoColor.accent : ArnoColor.surfaceRaised).color, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityRemoveTraits(isSelected ? [] : .isSelected)
        .accessibilityAddTraits(Self.traits(isSelected: isSelected))
    }
}
