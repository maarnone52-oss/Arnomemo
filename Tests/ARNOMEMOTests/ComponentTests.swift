import SwiftUI
import Testing
@testable import ARNOMEMO

@Suite("M01-P02 components & accessibility")
struct ComponentTests {
    @Test("Minimum tap target is 44 pt and every tappable component respects it")
    func tapTargets() {
        #expect(ArnoAccessibility.minimumTapTarget == 44)
        let sizes: [CGFloat] = [
            PrimaryButtonStyle.minimumHeight,
            DestructiveButtonStyle.minimumHeight,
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
    }

    @Test("Photo frame tilt stays small and photo frames keep a paper border")
    func photoFrame() {
        #expect(abs(PhotoFrame.defaultTilt) <= 4)
        #expect(PhotoFrame.borderRatio > 0 && PhotoFrame.borderRatio < 0.2)
    }

    @Test("Components can be constructed")
    @MainActor
    func construction() {
        _ = ComponentGallery().body
        _ = ArnoRow(title: "Call mum", subtitle: "Every day at 08:30") { Color.clear } trailing: { EmptyView() }.body
        _ = InlineError("Write the reminder text.").body
        _ = SectionLabel("Privacy").body
    }
}
