import SwiftUI

// Xcode canvas previews ("snapshot previews"): every screen in English,
// Italian and at an accessibility text size. No effect at run time.

#Preview("Shell · English") {
    AppShell(startSection: .reminders)
}

#Preview("Shell · Italiano") {
    AppShell(startSection: .characters)
        .environment(\.locale, Locale(identifier: "it"))
}

#Preview("Settings · Italiano · AX3") {
    NavigationStack { SectionScreen(section: .settings) }
        .environment(\.locale, Locale(identifier: "it"))
        .dynamicTypeSize(.accessibility3)
        .preferredColorScheme(.dark)
}

#Preview("Empty states") {
    TabView {
        ForEach(AppSection.allCases) { section in
            NavigationStack { SectionScreen(section: section) }
                .tabItem { Label(section.title, systemImage: section.systemImage) }
        }
    }
    .preferredColorScheme(.dark)
}

#Preview("Component gallery · English") {
    ComponentGallery()
}

#Preview("Component gallery · Italiano · AX5") {
    ComponentGallery(startsAtBottom: true)
        .environment(\.locale, Locale(identifier: "it"))
        .dynamicTypeSize(.accessibility5)
}
