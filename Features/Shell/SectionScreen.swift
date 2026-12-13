import SwiftUI

/// Content of one section. Until each feature arrives, sections show an
/// honest empty state that says what will appear and when; no fake data.
struct SectionScreen: View {
    let section: AppSection

    var body: some View {
        ZStack {
            ArnoColor.background.color.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: ArnoSpacing.xl) {
                    content
                }
                .frame(maxWidth: 640, alignment: .leading)
                .padding(ArnoSpacing.xl)
                .frame(maxWidth: .infinity)
            }
        }
        .navigationTitle(section.title)
    }

    @ViewBuilder private var content: some View {
        switch section {
        case .reminders:
            EmptyState(
                systemImage: AppSection.reminders.systemImage,
                title: "No reminders yet",
                message: "Your reminders will appear here, each one performed by a character. Creating them arrives with milestone M07."
            )
        case .characters:
            EmptyState(
                systemImage: AppSection.characters.systemImage,
                title: "No characters yet",
                message: "You will build characters from your own photos, which stay on this device. Photo import arrives with milestone M02."
            )
        case .animations:
            EmptyState(
                systemImage: AppSection.animations.systemImage,
                title: "No animations yet",
                message: "Animations always play the same way every time. The first ones arrive with milestone M05."
            )
        case .settings:
            SettingsContent()
        }
    }
}

/// Icon, title and explanation for a section with nothing in it yet.
struct EmptyState: View {
    let systemImage: String
    let title: LocalizedStringKey
    let message: LocalizedStringKey

    var body: some View {
        VStack(spacing: ArnoSpacing.l) {
            Image(systemName: systemImage)
                .font(ArnoFont.title)
                .foregroundStyle(ArnoColor.accent.color)
                .accessibilityHidden(true)
            Text(title)
                .font(ArnoFont.headline)
                .foregroundStyle(ArnoColor.textPrimary.color)
                .multilineTextAlignment(.center)
            Text(message)
                .font(ArnoFont.body)
                .foregroundStyle(ArnoColor.textSecondary.color)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, ArnoSpacing.xxxl)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// Settings: privacy facts and information about the app.
private struct SettingsContent: View {
    var body: some View {
        VStack(alignment: .leading, spacing: ArnoSpacing.m) {
            SectionLabel("Privacy")
            VStack(spacing: 0) {
                InfoRow(label: "Works without internet", value: "Always")
                Divider().overlay(Color.arnoHairline)
                InfoRow(label: "Data collection", value: "None")
            }
            .arnoCard(padding: ArnoSpacing.l)
        }
        VStack(alignment: .leading, spacing: ArnoSpacing.m) {
            SectionLabel("About")
            NavigationLink {
                DevelopmentScreen(info: .current)
            } label: {
                HStack {
                    Text("About ARNOMEMO")
                        .font(ArnoFont.bodyEmphasis)
                        .foregroundStyle(ArnoColor.textPrimary.color)
                    Spacer()
                    Text(verbatim: AppInfo.current.versionDescription)
                        .font(ArnoFont.label)
                        .foregroundStyle(ArnoColor.textSecondary.color)
                    Image(systemName: "chevron.right")
                        .font(ArnoFont.label)
                        .foregroundStyle(ArnoColor.textSecondary.color)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: ArnoAccessibility.minimumTapTarget)
                .arnoCard(padding: ArnoSpacing.l)
            }
            .buttonStyle(.plain)
        }
    }
}

/// Label on the left, value on the right; stacks at large text sizes.
private struct InfoRow: View {
    let label: LocalizedStringKey
    let value: LocalizedStringKey

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline) {
                labelText
                Spacer(minLength: ArnoSpacing.l)
                valueText
            }
            VStack(alignment: .leading, spacing: 2) {
                labelText
                valueText
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, ArnoSpacing.m)
        .accessibilityElement(children: .combine)
    }

    private var labelText: some View {
        Text(label).font(ArnoFont.body).foregroundStyle(ArnoColor.textPrimary.color)
    }

    private var valueText: some View {
        Text(value).font(ArnoFont.bodyEmphasis).foregroundStyle(ArnoColor.support.color)
    }
}
