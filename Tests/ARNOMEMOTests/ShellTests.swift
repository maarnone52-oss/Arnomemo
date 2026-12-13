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

    @Test("Tabs on every iPhone (also Plus/Max in landscape), sidebar on a wide iPad and on Mac")
    func layoutRule() {
        #expect(ShellLayout.style(sizeClass: .compact, device: .phone) == .tabs)
        #expect(ShellLayout.style(sizeClass: .regular, device: .phone) == .tabs)
        #expect(ShellLayout.style(sizeClass: nil, device: .phone) == .tabs)
        #expect(ShellLayout.style(sizeClass: .regular, device: .pad) == .sidebar)
        #expect(ShellLayout.style(sizeClass: .compact, device: .pad) == .tabs)
        #expect(ShellLayout.style(sizeClass: nil, device: .mac) == .sidebar)
        #expect(ShellLayout.style(sizeClass: .compact, device: .mac) == .sidebar)
    }

    @Test("A stored section id falls back to the default when unknown")
    func storedID() {
        #expect(AppSection(storedID: "settings") == .settings)
        #expect(AppSection(storedID: "removed-section") == .reminders)
        #expect(AppSection(storedID: "") == .reminders)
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
