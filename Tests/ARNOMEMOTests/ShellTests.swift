import SwiftUI
import Testing
@testable import ARNOMEMO

@Suite("M01-P03 app shell & navigation")
@MainActor
struct ShellTests {
    @Test("Four sections in the approved order")
    func sections() {
        #expect(AppSection.allCases == [.reminders, .characters, .animations, .settings])
        #expect(AppSection.allCases.map(\.id) == ["reminders", "characters", "animations", "settings"])
        #expect(AppSection.allCases.allSatisfy { !$0.systemImage.isEmpty })
        #expect(Set(AppSection.allCases.map(\.systemImage)).count == 4)
    }

    @Test("Section ids round-trip and unknown ids are rejected")
    func ids() {
        for section in AppSection.allCases {
            #expect(AppSection(id: section.id) == section)
        }
        #expect(AppSection(id: "Settings") == nil)
        #expect(AppSection(id: "") == nil)
    }

    @Test("The default section is Reminders")
    func defaultSection() {
        #expect(AppSection.default == .reminders)
    }

    @Test("Tabs on a compact iPhone, sidebar on iPad and Mac")
    func layoutRule() {
        #expect(ShellLayout.style(horizontalSizeClass: .compact, isMac: false) == .tabs)
        #expect(ShellLayout.style(horizontalSizeClass: nil, isMac: false) == .tabs)
        #expect(ShellLayout.style(horizontalSizeClass: .regular, isMac: false) == .sidebar)
        #expect(ShellLayout.style(horizontalSizeClass: .compact, isMac: true) == .sidebar)
        #expect(ShellLayout.style(horizontalSizeClass: nil, isMac: true) == .sidebar)
    }

    @Test("-ArnoSection selects the start section")
    func launchSection() {
        #expect(LaunchOptions(arguments: ["A", "-ArnoSection", "settings"]).startSection == .settings)
        #expect(LaunchOptions(arguments: ["A", "-ArnoSection", "nope"]).startSection == nil)
        #expect(LaunchOptions(arguments: ["A", "-ArnoSection"]).startSection == nil)
        #expect(LaunchOptions(arguments: ["A"]).startSection == nil)
    }

    @Test("Shell and every section construct")
    func construction() {
        _ = AppShell(startSection: nil).body
        for section in AppSection.allCases {
            _ = SectionScreen(section: section).body
        }
    }
}
