import Foundation
import SwiftUI
import Testing
@testable import ARNOMEMO
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

@Suite("M01-P01 design tokens")
struct DesignTokenTests {
    @Test("Tokens keep the approved sRGB values")
    func approvedValues() {
        #expect(ArnoColor.background.hex == "1B1F3B")
        #expect(ArnoColor.surface.hex == "272C4D")
        #expect(ArnoColor.surfaceRaised.hex == "323862")
        #expect(ArnoColor.textPrimary.hex == "F6F7FB")
        #expect(ArnoColor.textSecondary.hex == "BFC4D9")
        #expect(ArnoColor.inkOnLight.hex == "1B1F3B")
        #expect(ArnoColor.paper.hex == "F6F7FB")
        #expect(ArnoColor.accent.hex == "FFC94A")
        #expect(ArnoColor.support.hex == "3FC1C9")
        #expect(ArnoColor.sky.hex == "6B5BC8")
        #expect(ArnoColor.danger.hex == "FF8A80")
    }

    @Test("Contrast ratio formula matches WCAG reference values")
    func contrastFormula() {
        let black = ArnoColor(red: 0, green: 0, blue: 0)
        let white = ArnoColor(red: 255, green: 255, blue: 255)
        #expect(abs(black.contrastRatio(with: white) - 21) < 0.01)
        #expect(abs(white.contrastRatio(with: white) - 1) < 0.001)
        #expect(white.contrastRatio(with: black) == black.contrastRatio(with: white))
    }

    @Test("Every allowed text/background pair reaches WCAG AA (4.5:1)")
    func textContrast() {
        let pairs: [(ArnoColor, ArnoColor)] = [
            (.textPrimary, .background), (.textPrimary, .surface), (.textPrimary, .surfaceRaised),
            (.textSecondary, .background), (.textSecondary, .surface), (.textSecondary, .surfaceRaised),
            (.danger, .background), (.danger, .surface), (.danger, .surfaceRaised),
            (.inkOnLight, .paper), (.inkOnLight, .accent), (.inkOnLight, .support), (.textPrimary, .sky),
            (.accent, .background), (.accent, .surface), (.accent, .surfaceRaised),
        ]
        for (foreground, background) in pairs {
            #expect(foreground.contrastRatio(with: background) >= 4.5,
                    "\(foreground.hex) on \(background.hex) is \(foreground.contrastRatio(with: background))")
        }
    }

    @Test("Accent and support reach 3:1 against the background (non-text UI)")
    func accentContrast() {
        #expect(ArnoColor.accent.contrastRatio(with: .background) >= 3)
        #expect(ArnoColor.support.contrastRatio(with: .background) >= 3)
    }

    @Test("Spacing follows a strictly increasing 4-point scale")
    func spacingScale() {
        let scale = ArnoSpacing.scale
        #expect(scale == [4, 8, 12, 16, 24, 36, 48])
        #expect(scale.allSatisfy { $0.truncatingRemainder(dividingBy: 4) == 0 })
        #expect(zip(scale, scale.dropFirst()).allSatisfy { $0 < $1 })
    }

    @Test("Corner radii grow from photo to sheet")
    func radii() {
        #expect([ArnoRadius.photo, ArnoRadius.print, ArnoRadius.card, ArnoRadius.sheet] == [2, 6, 14, 20])
    }

    @Test("The asset catalog AccentColor equals the accent token")
    func accentAsset() throws {
        #if canImport(UIKit)
        let color = try #require(UIColor(named: "AccentColor"))
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        #expect(color.getRed(&r, green: &g, blue: &b, alpha: &a))
        #elseif canImport(AppKit)
        let named = try #require(NSColor(named: "AccentColor"))
        let color = try #require(named.usingColorSpace(.sRGB))
        let (r, g, b) = (color.redComponent, color.greenComponent, color.blueComponent)
        #endif
        let asset = ArnoColor(red: Int((r * 255).rounded()), green: Int((g * 255).rounded()), blue: Int((b * 255).rounded()))
        #expect(asset == ArnoColor.accent)
    }
}

@Suite("M01-P01 localization")
struct LocalizationTests {
    private func bundle(_ language: String) throws -> Bundle {
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"),
                                "\(language).lproj is missing from the app bundle")
        return try #require(Bundle(path: path))
    }

    @Test("Italian translations are built into the app", arguments: [
        ("Version", "Versione"),
        ("Step", "Passo"),
        ("Running on", "In esecuzione su"),
        ("Reminders performed by your own characters", "Promemoria recitati dai tuoi personaggi"),
        ("Works fully offline. Your photos never leave this device.",
         "Funziona senza internet. Le tue foto non lasciano mai questo dispositivo."),
        ("Project Foundation", "Fondamenta del progetto"),
    ])
    func italian(key: String, expected: String) throws {
        #expect(L10n.string(key, bundle: try bundle("it")) == expected)
    }

    @Test("English is the source language and Italian is shipped")
    func languages() {
        // The source language needs no .lproj of its own: its text is the key.
        #expect(Bundle.main.developmentLocalization == "en")
        #expect(Bundle.main.localizations.contains("it"))
    }

    @Test("A missing key falls back to the key itself")
    func fallback() {
        #expect(L10n.string("No such key 123", bundle: .main) == "No such key 123")
    }

    @Test("Every milestone title has an Italian translation")
    func milestoneTitles() throws {
        let italian = try bundle("it")
        for milestone in Roadmap.milestones {
            #expect(L10n.string(milestone.title, bundle: italian) != milestone.title,
                    "\(milestone.title) is not translated")
        }
    }
}

@Suite("M01-P04 design review fixes")
struct DesignReviewTests {
    @Test("Sidebar token matches the approved preview and keeps text readable")
    func sidebarToken() {
        #expect(ArnoColor.sidebar.hex == "181C36")
        #expect(ArnoColor.textPrimary.contrastRatio(with: .sidebar) >= 4.5)
        #expect(ArnoColor.textSecondary.contrastRatio(with: .sidebar) >= 4.5)
        #expect(ArnoColor.accent.contrastRatio(with: .sidebar) >= 4.5)
    }

    @Test("The LaunchBackground asset equals the background token")
    func launchBackgroundAsset() throws {
        #if canImport(UIKit)
        let color = try #require(UIColor(named: "LaunchBackground"))
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        #expect(color.getRed(&r, green: &g, blue: &b, alpha: &a))
        #elseif canImport(AppKit)
        let named = try #require(NSColor(named: "LaunchBackground"))
        let color = try #require(named.usingColorSpace(.sRGB))
        let (r, g, b) = (color.redComponent, color.greenComponent, color.blueComponent)
        #endif
        let asset = ArnoColor(red: Int((r * 255).rounded()), green: Int((g * 255).rounded()), blue: Int((b * 255).rounded()))
        #expect(asset == ArnoColor.background)
    }

    #if os(iOS)
    @Test("The iOS launch screen uses the dark background, not white")
    func launchScreen() throws {
        let launch = try #require(Bundle.main.infoDictionary?["UILaunchScreen"] as? [String: Any])
        #expect(launch["UIColorName"] as? String == "LaunchBackground")
    }
    #endif
}
