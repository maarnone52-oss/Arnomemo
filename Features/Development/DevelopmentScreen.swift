import SwiftUI

/// Development screen for milestone M00.
///
/// Visual idea: an instant-photo print resting on a night-blue table. The
/// print is the single memorable element; everything around it stays quiet.
/// The "photo" is a deterministic geometric placeholder drawn with Canvas,
/// standing in for the photo memories that arrive in later milestones.
struct DevelopmentScreen: View {
    let info: AppInfo

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var settled = false

    var body: some View {
        ZStack {
            ArnoColor.background.color.ignoresSafeArea()

            ScrollView {
                VStack(spacing: ArnoSpacing.xxl) {
                    instantPrint
                    details
                }
                .frame(maxWidth: ArnoLayout.narrowWidth)
                .padding(.horizontal, ArnoSpacing.xl)
                .padding(.vertical, ArnoSpacing.xxxl)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .preferredColorScheme(.dark)
        .onAppear {
            guard !reduceMotion else { settled = true; return }
            withAnimation(.spring(response: 0.9, dampingFraction: 0.62).delay(0.15)) {
                settled = true
            }
        }
    }

    // MARK: - Instant print (the one bold element)

    private var instantPrint: some View {
        VStack(spacing: 0) {
            PhotoPlaceholder()
                .aspectRatio(1, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: ArnoRadius.photo, style: .continuous))
                .accessibilityHidden(true)

            Text(info.name)
                .font(ArnoFont.wordmark)
                .kerning(3)
                .foregroundStyle(ArnoColor.inkOnLight.color)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                // Print border proportions mimic a real instant photo, so they
                // deliberately sit outside the spacing scale.
                .padding(.top, 22)
                .padding(.bottom, 26)
                .accessibilityAddTraits(.isHeader)
        }
        .padding(.horizontal, 18)
        .padding(.top, 18)
        .background(ArnoColor.paper.color, in: RoundedRectangle(cornerRadius: ArnoRadius.print, style: .continuous))
        .shadow(color: .black.opacity(0.45), radius: 24, x: 0, y: 18) // print-specific shadow, as approved in M00
        .rotationEffect(.degrees(settled ? -2.5 : -9))
        .offset(y: settled ? 0 : 12)
        .frame(maxWidth: ArnoLayout.printWidth)
    }

    // MARK: - Quiet details

    private var details: some View {
        VStack(spacing: ArnoSpacing.xl) {
            Text(LocalizedStringKey(info.subtitle))
                .font(ArnoFont.subtitle)
                .foregroundStyle(ArnoColor.textPrimary.color)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: 0) {
                DetailRow(label: "Version", value: info.versionDescription)
                Divider().overlay(Color.arnoHairline)
                DetailRow(label: "Milestone", value: "\(info.milestone.code) \(L10n.string(info.milestone.title))")
                Divider().overlay(Color.arnoHairline)
                DetailRow(label: "Step", value: info.promptCode)
                Divider().overlay(Color.arnoHairline)
                DetailRow(label: "Running on", value: L10n.string(PlatformInfo.displayName))
            }
            .padding(.horizontal, ArnoSpacing.l)
            .background(ArnoColor.surface.color, in: RoundedRectangle(cornerRadius: ArnoRadius.card, style: .continuous))

            Label(LocalizedStringKey(OfflinePolicy.summary), systemImage: "lock.shield")
                .font(ArnoFont.caption)
                .foregroundStyle(ArnoColor.textSecondary.color)
                .multilineTextAlignment(.center)
        }
    }
}

// MARK: - Components

private struct DetailRow: View {
    let label: LocalizedStringKey
    let value: String

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline) {
                labelText
                Spacer(minLength: ArnoSpacing.l)
                valueText.multilineTextAlignment(.trailing)
            }
            VStack(alignment: .leading, spacing: ArnoLayout.tightGap) {
                labelText
                valueText
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, ArnoSpacing.m)
        .accessibilityElement(children: .combine)
    }

    private var labelText: some View {
        Text(label)
            .font(ArnoFont.label)
            .foregroundStyle(ArnoColor.textSecondary.color)
    }

    private var valueText: some View {
        Text(verbatim: value)
            .font(ArnoFont.bodyEmphasis)
            .foregroundStyle(ArnoColor.textPrimary.color)
    }
}

/// Deterministic placeholder "photo": a sun-flash disc over layered hills.
/// No randomness, so it renders identically on every device and run.
private struct PhotoPlaceholder: View {
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(ArnoColor.sky.color))

            let sun = CGRect(x: w * 0.56, y: h * 0.16, width: w * 0.30, height: w * 0.30)
            context.fill(Path(ellipseIn: sun), with: .color(ArnoColor.accent.color))

            var back = Path()
            back.move(to: CGPoint(x: 0, y: h * 0.70))
            back.addCurve(to: CGPoint(x: w, y: h * 0.58),
                          control1: CGPoint(x: w * 0.30, y: h * 0.48),
                          control2: CGPoint(x: w * 0.62, y: h * 0.74))
            back.addLine(to: CGPoint(x: w, y: h))
            back.addLine(to: CGPoint(x: 0, y: h))
            back.closeSubpath()
            context.fill(back, with: .color(ArnoColor.support.color))

            var front = Path()
            front.move(to: CGPoint(x: 0, y: h * 0.86))
            front.addCurve(to: CGPoint(x: w, y: h * 0.80),
                           control1: CGPoint(x: w * 0.36, y: h * 0.70),
                           control2: CGPoint(x: w * 0.70, y: h * 0.96))
            front.addLine(to: CGPoint(x: w, y: h))
            front.addLine(to: CGPoint(x: 0, y: h))
            front.closeSubpath()
            context.fill(front, with: .color(ArnoColor.background.color))
        }
    }
}

#Preview("Development screen") {
    DevelopmentScreen(info: .make(infoDictionary: nil))
}
