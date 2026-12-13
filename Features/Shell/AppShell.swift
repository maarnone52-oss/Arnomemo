import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Top-level navigation: tab bar on iPhone, sidebar on iPad and Mac.
/// The selected section is remembered per window.
struct AppShell: View {
    let startSection: AppSection?

    @SceneStorage("shell.section") private var storedSection = AppSection.default.id
    @State private var appliedStartSection = false
    @State private var columns = NavigationSplitViewVisibility.all
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif

    var body: some View {
        Group {
            switch ShellLayout.style(sizeClass: sizeClass, device: device) {
            case .tabs: tabs
            case .sidebar: sidebar
            }
        }
        .tint(ArnoColor.accent.color)
        .preferredColorScheme(.dark)
        .onAppear {
            // Apply the launch argument once, not on every layout change.
            guard !appliedStartSection else { return }
            appliedStartSection = true
            if let startSection { storedSection = startSection.id }
        }
    }

    // MARK: Layouts

    private var tabs: some View {
        TabView(selection: selection) {
            ForEach(AppSection.allCases) { section in
                NavigationStack {
                    SectionScreen(section: section)
                }
                .tabItem { Label(section.title, systemImage: section.systemImage) }
                .tag(section)
            }
        }
    }

    private var sidebar: some View {
        NavigationSplitView(columnVisibility: $columns) {
            // Custom rows (not List selection) so the selected row looks the
            // same on iPad and Mac, as in the approved preview: dark row,
            // light text, yellow icon only on the selected section.
            ScrollView {
                VStack(alignment: .leading, spacing: ArnoSpacing.xs) {
                    ForEach(AppSection.allCases) { section in
                        SidebarRow(section: section, isSelected: selection.wrappedValue == section) {
                            selection.wrappedValue = section
                        }
                    }
                }
                .padding(.horizontal, ArnoSpacing.m)
                .padding(.top, ArnoSpacing.s)
            }
            .background(ArnoColor.sidebar.color)
            .navigationTitle(Text(verbatim: "ARNOMEMO"))
            #if os(macOS)
            .navigationSplitViewColumnWidth(min: ArnoLayout.sidebarMinWidth, ideal: ArnoLayout.sidebarIdealWidth)
            #endif
        } detail: {
            NavigationStack {
                SectionScreen(section: selection.wrappedValue)
            }
            // A new stack per section: screens pushed in one section
            // (e.g. About) never linger when another section is picked.
            .id(selection.wrappedValue)
        }
        .navigationSplitViewStyle(.balanced)
    }

    // MARK: Selection

    private var selection: Binding<AppSection> {
        Binding(
            get: { AppSection(storedID: storedSection) },
            set: { storedSection = $0.id }
        )
    }

    private var device: ShellDevice {
        #if os(macOS)
        return .mac
        #else
        return UIDevice.current.userInterfaceIdiom == .pad ? .pad : .phone
        #endif
    }

    private var sizeClass: ShellSizeClass? {
        #if os(iOS)
        switch horizontalSizeClass {
        case .compact: return .compact
        case .regular: return .regular
        default: return nil
        }
        #else
        return nil
        #endif
    }
}

/// One sidebar entry, styled like the approved preview.
struct SidebarRow: View {
    let section: AppSection
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label {
                Text(section.title)
                    .font(ArnoFont.bodyEmphasis)
                    .foregroundStyle((isSelected ? ArnoColor.textPrimary : ArnoColor.textSecondary).color)
            } icon: {
                Image(systemName: section.systemImage)
                    .foregroundStyle((isSelected ? ArnoColor.accent : ArnoColor.textSecondary).color)
            }
            .frame(maxWidth: .infinity, minHeight: ArnoAccessibility.minimumTapTarget, alignment: .leading)
            .padding(.horizontal, ArnoSpacing.m)
            .background(
                RoundedRectangle(cornerRadius: ArnoRadius.row, style: .continuous)
                    .fill(isSelected ? ArnoColor.surface.color : .clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}
