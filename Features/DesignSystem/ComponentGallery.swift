import SwiftUI

/// Development-only page that shows every design-system component.
/// Opened with the launch argument `-ArnoComponentGallery` (CI screenshots).
struct ComponentGallery: View {
    @State private var animation = "Wave"
    @State private var active = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let animations: [LocalizedStringKey] = ["Wave", "Jump", "Spin", "Applause"]
    private let animationKeys = ["Wave", "Jump", "Spin", "Applause"]

    var body: some View {
        ZStack {
            ArnoColor.background.color.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: ArnoSpacing.xl) {
                    Text("Component gallery")
                        .font(ArnoFont.title)
                        .foregroundStyle(ArnoColor.textPrimary.color)
                        .accessibilityAddTraits(.isHeader)

                    // Live preview first, the controls that change it below
                    // (owner rule for live-adjusting controls).
                    SectionLabel("Preview")
                    PhotoFrame(caption: LocalizedStringKey(animation)) {
                        GalleryStage(animation: animation, reduceMotion: reduceMotion)
                            .aspectRatio(4 / 3, contentMode: .fit)
                    }
                    .frame(maxWidth: 320)
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .combine)

                    SectionLabel("Animation")
                    FlowRow {
                        ForEach(Array(animationKeys.enumerated()), id: \.offset) { index, key in
                            ArnoChip(animations[index], isSelected: animation == key) {
                                withAnimation(ArnoAccessibility.animation(.easeInOut(duration: 0.2), reduceMotion: reduceMotion)) {
                                    animation = key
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
                }
                .frame(maxWidth: 560)
                .padding(ArnoSpacing.xl)
                .frame(maxWidth: .infinity)
            }
        }
        .preferredColorScheme(.dark)
    }
}

/// Static stage for the preview: sky, sun and a face-like circle whose
/// position depends on the selected animation (no movement needed).
private struct GalleryStage: View {
    let animation: String
    let reduceMotion: Bool

    var body: some View {
        Canvas { context, size in
            let w = size.width, h = size.height
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(ArnoColor.sky.color))
            context.fill(Path(ellipseIn: CGRect(x: w * 0.7, y: h * 0.12, width: w * 0.18, height: w * 0.18)),
                         with: .color(ArnoColor.accent.color))
            var ground = Path()
            ground.addRect(CGRect(x: 0, y: h * 0.78, width: w, height: h * 0.22))
            context.fill(ground, with: .color(ArnoColor.support.color))
            let lift: CGFloat = animation == "Jump" ? 0.18 : 0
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
            let size = view.sizeThatFits(.unspecified)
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
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX { x = bounds.minX; y += lineHeight + spacing; lineHeight = 0 }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
    }
}
