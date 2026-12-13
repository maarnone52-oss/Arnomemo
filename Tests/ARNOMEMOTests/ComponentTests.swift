import SwiftUI
import Testing
@testable import ARNOMEMO

@Suite("M01-P02 components & accessibility")
@MainActor
struct ComponentTests {
    @Test("Minimum tap target is 44 pt and every tappable component respects it")
    func tapTargets() {
        #expect(ArnoAccessibility.minimumTapTarget == 44)
        let sizes: [CGFloat] = [
            PrimaryButtonStyle.minimumHeight,
            DestructiveButtonStyle.minimumHeight,
            SecondaryButtonStyle.minimumHeight,
            CircleIconButton.diameter,
            ArnoChip.minimumHeight,
        ]
        for size in sizes {
            #expect(size >= ArnoAccessibility.minimumTapTarget)
        }
    }

    @Test("Only selected chips carry the isSelected trait")
    func chipTraits() {
        #expect(ArnoChip.traits(isSelected: true).contains(.isSelected))
        #expect(ArnoChip.traits(isSelected: true).contains(.isButton))
        #expect(!ArnoChip.traits(isSelected: false).contains(.isSelected))
        #expect(ArnoChip.traits(isSelected: false).contains(.isButton))
    }

    @Test("Reduce Motion removes animations")
    func reduceMotion() {
        #expect(ArnoAccessibility.animation(.easeInOut, reduceMotion: true) == nil)
        #expect(ArnoAccessibility.animation(.easeInOut, reduceMotion: false) != nil)
    }

    @Test("Every component color pair reaches WCAG AA")
    func componentContrast() {
        #expect(!ArnoComponentColors.pairs.isEmpty)
        for pair in ArnoComponentColors.pairs {
            #expect(pair.foreground.contrastRatio(with: pair.background) >= 4.5,
                    "\(pair.name): \(pair.foreground.hex) on \(pair.background.hex)")
        }
    }

    @Test("The component gallery opens only with its launch argument")
    func launchOptions() {
        #expect(LaunchOptions(arguments: ["ARNOMEMO", "-ArnoComponentGallery"]).showsComponentGallery)
        #expect(!LaunchOptions(arguments: ["ARNOMEMO"]).showsComponentGallery)
        #expect(!LaunchOptions(arguments: ["ARNOMEMO", "-AppleLanguages", "(it)"]).showsComponentGallery)
        #expect(LaunchOptions(arguments: ["ARNOMEMO", "-ArnoComponentGallery", "-ArnoGalleryBottom"]).galleryStartsAtBottom)
        #expect(!LaunchOptions(arguments: ["ARNOMEMO", "-ArnoComponentGallery"]).galleryStartsAtBottom)
        #expect(LaunchOptions(arguments: ["ARNOMEMO", "-ArnoSamplePhotos"]).loadsSamplePhotos)
        #expect(!LaunchOptions(arguments: ["ARNOMEMO"]).loadsSamplePhotos)
    }

    @Test("Photo frame tilt stays small")
    func photoFrame() {
        #expect(abs(PhotoFrameMetrics.tilt) <= 4)
        #expect(PhotoFrameMetrics.tilt != 0)
    }

    @Test("Components can be constructed")
    func construction() {
        _ = ComponentGallery().body
        _ = ArnoRow(title: "Call mum", subtitle: "Every day at 08:30") { Color.clear } trailing: { EmptyView() }.body
        _ = InlineError("Write the reminder text.").body
        _ = SectionLabel("Privacy").body
    }
}
