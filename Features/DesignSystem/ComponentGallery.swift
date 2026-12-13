import SwiftUI

/// Development-only page that shows every design-system component.
/// Opened with the launch argument `-ArnoComponentGallery` (CI screenshots);
/// `-ArnoGalleryBottom` scrolls to the end so a second screenshot shows the
/// lower components at large text sizes.
struct ComponentGallery: View {
    var startsAtBottom = false

    @State private var animation = GalleryAnimation.wave
    @State private var active = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            ArnoColor.background.color.ignoresSafeArea()
            ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: ArnoSpacing.xl) {
                    Text("Component gallery")
                        .font(ArnoFont.title)
                        .foregroundStyle(ArnoColor.textPrimary.color)
                        .accessibilityAddTraits(.isHeader)

                    // Live preview first, the controls that change it below
                    // (owner rule for live-adjusting controls).
                    SectionLabel("Preview")
                    PhotoFrame(caption: animation.title) {
                        GalleryStage(animation: animation)
                            .aspectRatio(4 / 3, contentMode: .fit)
                    }
                    .frame(maxWidth: ArnoLayout.printWidth)
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .combine)

                    SectionLabel("Animation")
                    FlowRow {
                        ForEach(GalleryAnimation.allCases) { item in
                            ArnoChip(item.title, isSelected: animation == item) {
                                withAnimation(ArnoAccessibility.animation(.easeInOut(duration: 0.2), reduceMotion: reduceMotion)) {
                                    animation = item
                                }
                            }
                        }
                    }

                    SectionLabel("Rows")
                    ArnoRow(title: "Take your medicine", subtitle: "Every day at 08:30") {
                        Circle().fill(ArnoColor.accent.color).frame(width: 44, height: 44).accessibilityHidden(true)
                    } trailing: {
                        Toggle("Reminder active", isOn: $active)
                            .labelsHidden()
                            .tint(ArnoColor.support.color)
                    }

                    SectionLabel("Buttons")
                    HStack {
                        Spacer()
                        CircleIconButton(systemImage: "plus", accessibilityLabel: "Add reminder") {}
                    }
                    Button("Play again") {}
                        .buttonStyle(PrimaryButtonStyle())
                    Button("Delete reminder") {}
                        .buttonStyle(DestructiveButtonStyle())

                    SectionLabel("Error")
                    InlineError("Write the reminder text.")
                        .id(GalleryAnchor.bottom)
                }
                .frame(maxWidth: ArnoLayout.readableWidth)
                .padding(ArnoSpacing.xl)
                .frame(maxWidth: .infinity)
            }
            .onAppear {
                if startsAtBottom { proxy.scrollTo(GalleryAnchor.bottom, anchor: .bottom) }
            }
            }
        }
        .preferredColorScheme(.dark)
    }
}

private enum GalleryAnchor: Hashable { case bottom }

enum GalleryAnimation: String, CaseIterable, Identifiable {
    case wave = "Wave", jump = "Jump", spin = "Spin", applause = "Applause"
    var id: Self { self }
    /// Catalog key (entries marked `extractionState: manual`).
    var title: LocalizedStringKey { LocalizedStringKey(rawValue) }
}

/// Static stage for the preview: sky, sun and a face-like circle whose
/// position depends on the selected animation (no movement needed).
private struct GalleryStage: View {
    let animation: GalleryAnimation

    var body: some View {
        Canvas { context, size in
            let w = size.width, h = size.height
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(ArnoColor.sky.color))
            context.fill(Path(ellipseIn: CGRect(x: w * 0.7, y: h * 0.12, width: w * 0.18, height: w * 0.18)),
                         with: .color(ArnoColor.accent.color))
            var ground = Path()
            ground.addRect(CGRect(x: 0, y: h * 0.78, width: w, height: h * 0.22))
            context.fill(ground, with: .color(ArnoColor.support.color))
            let lift: CGFloat = animation == .jump ? 0.18 : 0
            let face = CGRect(x: w * 0.38, y: h * (0.42 - lift), width: w * 0.24, height: w * 0.24)
            context.fill(Path(ellipseIn: face), with: .color(ArnoColor.paper.color))
        }
    }
}

/// Wraps items onto new lines when they do not fit (chips at large text sizes).
struct FlowRow: Layout {
    var spacing: CGFloat = ArnoSpacing.s

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, lineHeight: CGFloat = 0, maxX: CGFloat = 0
        for view in subviews {
            let size = Self.size(of: view, maxWidth: width)
            if x > 0, x + size.width > width { x = 0; y += lineHeight + spacing; lineHeight = 0 }
            x += size.width + spacing
            maxX = max(maxX, x - spacing)
            lineHeight = max(lineHeight, size.height)
        }
        return CGSize(width: min(maxX, width), height: y + lineHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, lineHeight: CGFloat = 0
        for view in subviews {
            let size = Self.size(of: view, maxWidth: bounds.width)
            if x > bounds.minX, x + size.width > bounds.maxX { x = bounds.minX; y += lineHeight + spacing; lineHeight = 0 }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
    }

    /// Ideal size, but never wider than a line: long items wrap their text.
    private static func size(of view: LayoutSubview, maxWidth: CGFloat) -> CGSize {
        let ideal = view.sizeThatFits(.unspecified)
        guard ideal.width > maxWidth, maxWidth.isFinite else { return ideal }
        return view.sizeThatFits(ProposedViewSize(width: maxWidth, height: nil))
    }
}
