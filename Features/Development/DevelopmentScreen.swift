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
            ArnoPalette.table.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 36) {
                    instantPrint
                    details
                }
                .frame(maxWidth: 460)
                .padding(.horizontal, 24)
                .padding(.vertical, 48)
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
                .clipShape(RoundedRectangle(cornerRadius: 2, style: .continuous))
                .accessibilityHidden(true)

            Text(info.name)
                .font(.system(.largeTitle, design: .rounded, weight: .heavy))
                .kerning(3)
                .foregroundStyle(ArnoPalette.ink)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .padding(.top, 22)
                .padding(.bottom, 26)
                .accessibilityAddTraits(.isHeader)
        }
        .padding(.horizontal, 18)
        .padding(.top, 18)
        .background(ArnoPalette.paper, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        .shadow(color: .black.opacity(0.45), radius: 24, x: 0, y: 18)
        .rotationEffect(.degrees(settled ? -2.5 : -9))
        .offset(y: settled ? 0 : 12)
        .frame(maxWidth: 340)
    }

    // MARK: - Quiet details

    private var details: some View {
        VStack(spacing: 22) {
            Text(info.subtitle)
                .font(.system(.title3, design: .rounded, weight: .medium))
                .foregroundStyle(ArnoPalette.paper)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: 0) {
                DetailRow(label: "Version", value: info.versionDescription)
                Divider().overlay(ArnoPalette.hairline)
                DetailRow(label: "Milestone", value: "\(info.milestone.code) \(info.milestone.title)")
                Divider().overlay(ArnoPalette.hairline)
                DetailRow(label: "Step", value: info.promptCode)
                Divider().overlay(ArnoPalette.hairline)
                DetailRow(label: "Running on", value: PlatformInfo.displayName)
            }
            .padding(.horizontal, 16)
            .background(ArnoPalette.tableRaised, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            Label(OfflinePolicy.summary, systemImage: "lock.shield")
                .font(.system(.footnote, design: .rounded))
                .foregroundStyle(ArnoPalette.muted)
                .multilineTextAlignment(.center)
        }
    }
}

// MARK: - Components

private struct DetailRow: View {
    let label: String
    let value: String

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline) {
                labelText
                Spacer(minLength: 16)
                valueText.multilineTextAlignment(.trailing)
            }
            VStack(alignment: .leading, spacing: 2) {
                labelText
                valueText
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 12)
        .accessibilityElement(children: .combine)
    }

    private var labelText: some View {
        Text(label)
            .font(.system(.subheadline, design: .rounded))
            .foregroundStyle(ArnoPalette.muted)
    }

    private var valueText: some View {
        Text(value)
            .font(.system(.body, design: .rounded, weight: .semibold))
            .foregroundStyle(ArnoPalette.paper)
    }
}

/// Deterministic placeholder "photo": a sun-flash disc over layered hills.
/// No randomness, so it renders identically on every device and run.
private struct PhotoPlaceholder: View {
    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(ArnoPalette.sky))

            let sun = CGRect(x: w * 0.56, y: h * 0.16, width: w * 0.30, height: w * 0.30)
            context.fill(Path(ellipseIn: sun), with: .color(ArnoPalette.flash))

            var back = Path()
            back.move(to: CGPoint(x: 0, y: h * 0.70))
            back.addCurve(to: CGPoint(x: w, y: h * 0.58),
                          control1: CGPoint(x: w * 0.30, y: h * 0.48),
                          control2: CGPoint(x: w * 0.62, y: h * 0.74))
            back.addLine(to: CGPoint(x: w, y: h))
            back.addLine(to: CGPoint(x: 0, y: h))
            back.closeSubpath()
            context.fill(back, with: .color(ArnoPalette.lagoon))

            var front = Path()
            front.move(to: CGPoint(x: 0, y: h * 0.86))
            front.addCurve(to: CGPoint(x: w, y: h * 0.80),
                           control1: CGPoint(x: w * 0.36, y: h * 0.70),
                           control2: CGPoint(x: w * 0.70, y: h * 0.96))
            front.addLine(to: CGPoint(x: w, y: h))
            front.addLine(to: CGPoint(x: 0, y: h))
            front.closeSubpath()
            context.fill(front, with: .color(ArnoPalette.table))
        }
    }
}

// MARK: - Palette

/// Development palette. Formalised into a design system in M01.
enum ArnoPalette {
    /// Night-blue table the print rests on.
    static let table = Color(red: 0.106, green: 0.122, blue: 0.231)       // #1B1F3B
    static let tableRaised = Color(red: 0.153, green: 0.173, blue: 0.302) // #272C4D
    /// Photo paper (cool white, not cream).
    static let paper = Color(red: 0.965, green: 0.969, blue: 0.984)       // #F6F7FB
    static let ink = Color(red: 0.106, green: 0.122, blue: 0.231)         // #1B1F3B
    /// Camera-flash yellow.
    static let flash = Color(red: 1.0, green: 0.788, blue: 0.290)         // #FFC94A
    static let lagoon = Color(red: 0.247, green: 0.757, blue: 0.788)      // #3FC1C9
    static let sky = Color(red: 0.420, green: 0.357, blue: 0.784)         // #6B5BC8
    /// Secondary text on the table; ~7:1 contrast against `table`.
    static let muted = Color(red: 0.749, green: 0.769, blue: 0.851)       // #BFC4D9
    static let hairline = Color.white.opacity(0.08)
}

#Preview("Development screen") {
    DevelopmentScreen(info: .make(infoDictionary: nil))
}
