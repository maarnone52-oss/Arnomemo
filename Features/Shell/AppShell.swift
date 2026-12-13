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
            List(AppSection.allCases, selection: optionalSelection) { section in
                NavigationLink(value: section) {
                    Label(section.title, systemImage: section.systemImage)
                        .font(ArnoFont.body)
                }
            }
            .scrollContentBackground(.hidden)
            .background(ArnoColor.sidebar.color)
            .navigationTitle(Text(verbatim: "ARNOMEMO"))
            #if os(macOS)
            .navigationSplitViewColumnWidth(min: 200, ideal: 230)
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

    private var optionalSelection: Binding<AppSection?> {
        Binding(
            get: { AppSection(storedID: storedSection) },
            set: { if let section = $0 { storedSection = section.id } }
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
