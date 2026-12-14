import SwiftUI
import ArnomemoDiagnostics

// Xcode canvas previews ("snapshot previews") of the shell, sections and
// gallery in English, Italian and accessibility text sizes. No effect at run
// time. Note: run-time keys looked up with `L10n.string` (development screen)
// follow the canvas language, not the `locale` environment.

#Preview("Shell · English") {
    AppShell(startSection: .reminders)
        .environment(PhotoImportModel(library: FilePhotoLibrary(folder: FileManager.default.temporaryDirectory.appendingPathComponent("preview-photos")), logger: NullLogger()))
        .environment(CutoutLibraryModel(store: FileCutoutStore(folder: FileManager.default.temporaryDirectory.appendingPathComponent("preview-cutouts")), logger: NullLogger()))
}

#Preview("Shell · Italiano") {
    AppShell(startSection: .characters)
        .environment(PhotoImportModel(library: FilePhotoLibrary(folder: FileManager.default.temporaryDirectory.appendingPathComponent("preview-photos")), logger: NullLogger()))
        .environment(CutoutLibraryModel(store: FileCutoutStore(folder: FileManager.default.temporaryDirectory.appendingPathComponent("preview-cutouts")), logger: NullLogger()))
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
    .environment(PhotoImportModel(library: FilePhotoLibrary(folder: FileManager.default.temporaryDirectory.appendingPathComponent("preview-photos")), logger: NullLogger()))
        .environment(CutoutLibraryModel(store: FileCutoutStore(folder: FileManager.default.temporaryDirectory.appendingPathComponent("preview-cutouts")), logger: NullLogger()))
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

#Preview("iPad sidebar · Italiano", traits: .landscapeLeft) {
    AppShell(startSection: .settings)
        .environment(PhotoImportModel(library: FilePhotoLibrary(folder: FileManager.default.temporaryDirectory.appendingPathComponent("preview-photos")), logger: NullLogger()))
        .environment(CutoutLibraryModel(store: FileCutoutStore(folder: FileManager.default.temporaryDirectory.appendingPathComponent("preview-cutouts")), logger: NullLogger()))
        .environment(\.locale, Locale(identifier: "it"))
}
