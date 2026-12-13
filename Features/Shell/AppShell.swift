import SwiftUI

/// Top-level navigation: tab bar on iPhone, sidebar on iPad and Mac.
/// The selected section is remembered per window.
struct AppShell: View {
    let startSection: AppSection?

    @SceneStorage("shell.section") private var storedSection = AppSection.default.id
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif

    var body: some View {
        Group {
            switch ShellLayout.style(sizeClass: sizeClass, isMac: isMac) {
            case .tabs: tabs
            case .sidebar: sidebar
            }
        }
        .tint(ArnoColor.accent.color)
        .preferredColorScheme(.dark)
        .onAppear {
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
        NavigationSplitView {
            List(AppSection.allCases, selection: optionalSelection) { section in
                NavigationLink(value: section) {
                    Label(section.title, systemImage: section.systemImage)
                        .font(ArnoFont.body)
                }
            }
            .navigationTitle(Text(verbatim: "ARNOMEMO"))
            #if os(macOS)
            .navigationSplitViewColumnWidth(min: 200, ideal: 230)
            #endif
        } detail: {
            NavigationStack {
                SectionScreen(section: selection.wrappedValue)
            }
        }
    }

    // MARK: Selection

    private var selection: Binding<AppSection> {
        Binding(
            get: { AppSection(id: storedSection) ?? .default },
            set: { storedSection = $0.id }
        )
    }

    private var optionalSelection: Binding<AppSection?> {
        Binding(
            get: { AppSection(id: storedSection) ?? .default },
            set: { if let section = $0 { storedSection = section.id } }
        )
    }

    private var isMac: Bool {
        #if os(macOS)
        return true
        #else
        return false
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
