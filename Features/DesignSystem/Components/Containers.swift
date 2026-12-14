import SwiftUI

extension View {
    /// Dark rounded card on the background.
    func arnoCard(padding: CGFloat = ArnoSpacing.l) -> some View {
        self
            .padding(padding)
            .background(ArnoColor.surface.color, in: RoundedRectangle(cornerRadius: ArnoRadius.card, style: .continuous))
    }
}

/// Small label above a group of rows ("Privacy", "Notifications").
struct SectionLabel: View {
    let text: LocalizedStringKey
    init(_ text: LocalizedStringKey) { self.text = text }

    var body: some View {
        Text(text)
            .font(ArnoFont.label)
            .foregroundStyle(ArnoColor.textSecondary.color)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Error message shown under the field it refers to.
struct InlineError: View {
    let text: LocalizedStringKey
    /// When the same problem happened several times, shown as "(3)".
    let count: Int
    init(_ text: LocalizedStringKey, count: Int = 1) {
        self.text = text
        self.count = count
    }

    var body: some View {
        Label {
            if count > 1 {
                Text(text) + Text(verbatim: " ") + Text("(\(count))")
            } else {
                Text(text)
            }
        } icon: { Image(systemName: "exclamationmark.circle") }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(count > 1 ? Text(text) + Text(verbatim: ", ") + Text("\(count) times") : Text(text))
            .font(ArnoFont.label)
            .foregroundStyle(ArnoColor.danger.color)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// List row: leading picture, title, optional subtitle, trailing control.
/// Title and subtitle read as one VoiceOver element; the trailing control
/// stays separately reachable. At accessibility text sizes the trailing
/// control moves under the text instead of squeezing it.
struct ArnoRow<Leading: View, Trailing: View>: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey?
    let leading: Leading
    let trailing: Trailing

    @Environment(\.dynamicTypeSize) private var typeSize

    init(
        title: LocalizedStringKey,
        subtitle: LocalizedStringKey? = nil,
        @ViewBuilder leading: () -> Leading,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.title = title
        self.subtitle = subtitle
        self.leading = leading()
        self.trailing = trailing()
    }

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: ArnoSpacing.m))
            : AnyLayout(HStackLayout(alignment: .center, spacing: ArnoSpacing.m))
        layout {
            HStack(spacing: ArnoSpacing.m) {
                leading
                VStack(alignment: .leading, spacing: ArnoLayout.tightGap) {
                    Text(title)
                        .font(ArnoFont.bodyEmphasis)
                        .foregroundStyle(ArnoColor.textPrimary.color)
                    if let subtitle {
                        Text(subtitle)
                            .font(ArnoFont.label)
                            .foregroundStyle(ArnoColor.textSecondary.color)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .accessibilityElement(children: .combine)
            trailing
        }
        .frame(minHeight: ArnoAccessibility.minimumTapTarget)
        .arnoCard(padding: ArnoSpacing.m)
    }
}
