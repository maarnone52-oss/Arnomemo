import SwiftUI

/// Accessibility baseline shared by every component.
enum ArnoAccessibility {
    /// Apple's minimum comfortable tap target.
    static let minimumTapTarget: CGFloat = 44

    /// Returns `nil` under Reduce Motion so state changes happen without movement.
    static func animation(_ animation: Animation, reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : animation
    }
}

/// Foreground/background pairs used by the components. The contrast test
/// checks every pair against WCAG AA; add a pair when a component gains one.
enum ArnoComponentColors {
    struct Pair: Sendable {
        let name: String
        let foreground: ArnoColor
        let background: ArnoColor
    }

    static let pairs: [Pair] = [
        Pair(name: "primary button", foreground: .inkOnLight, background: .accent),
        Pair(name: "destructive button", foreground: .danger, background: .background),
        Pair(name: "destructive button on surface", foreground: .danger, background: .surface),
        Pair(name: "secondary button", foreground: .accent, background: .background),
        Pair(name: "icon button", foreground: .inkOnLight, background: .accent),
        Pair(name: "row title", foreground: .textPrimary, background: .surface),
        Pair(name: "row subtitle", foreground: .textSecondary, background: .surface),
        Pair(name: "chip", foreground: .textPrimary, background: .surfaceRaised),
        Pair(name: "chip selected", foreground: .inkOnLight, background: .accent),
        Pair(name: "section label", foreground: .textSecondary, background: .background),
        Pair(name: "inline error", foreground: .danger, background: .surface),
        Pair(name: "photo frame caption", foreground: .inkOnLight, background: .paper),
        Pair(name: "toggle on tint", foreground: .support, background: .surface),
        Pair(name: "sidebar row", foreground: .textSecondary, background: .sidebar),
        Pair(name: "sidebar row selected", foreground: .textPrimary, background: .surface),
        Pair(name: "sidebar icon selected", foreground: .accent, background: .surface),
    ]
}

/// Parsed launch arguments (development aids only).
struct LaunchOptions {
    /// `-ArnoComponentGallery` opens the component gallery (used by CI screenshots).
    let showsComponentGallery: Bool
    /// `-ArnoGalleryBottom` starts the gallery scrolled to the end.
    let galleryStartsAtBottom: Bool
    /// `-ArnoSection <id>` opens a given section (CI screenshots).
    let startSection: AppSection?
    /// `-ArnoSamplePhotos` imports drawn sample photos at launch (CI screenshots, debug builds).
    let loadsSamplePhotos: Bool
    /// `-ArnoOpenFirstPhoto` opens the newest photo's detail (CI screenshots, debug builds).
    let opensFirstPhoto: Bool
    /// `-ArnoOpenEditor` opens the newest photo in the character editor with
    /// a sample placement (CI screenshots, debug builds).
    let opensEditor: Bool
    /// `-ArnoSaveCutout` saves one cut-out when the editor opens (CI screenshots, debug builds).
    let savesCutout: Bool

    init(arguments: [String] = ProcessInfo.processInfo.arguments) {
        showsComponentGallery = arguments.contains("-ArnoComponentGallery")
        galleryStartsAtBottom = arguments.contains("-ArnoGalleryBottom")
        startSection = LaunchOptions.section(in: arguments)
        loadsSamplePhotos = arguments.contains("-ArnoSamplePhotos")
        opensFirstPhoto = arguments.contains("-ArnoOpenFirstPhoto") || arguments.contains("-ArnoOpenEditor")
            || arguments.contains("-ArnoSaveCutout")
        opensEditor = arguments.contains("-ArnoOpenEditor") || arguments.contains("-ArnoSaveCutout")
        savesCutout = arguments.contains("-ArnoSaveCutout")
    }
}
