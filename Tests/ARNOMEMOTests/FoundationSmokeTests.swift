import Foundation
import Testing
@testable import ARNOMEMO

/// Smoke tests for milestone M00-P01 (Swift Testing, Xcode 16+).
@Suite("M00 foundation smoke tests")
struct FoundationSmokeTests {

    @Test("App identity is ARNOMEMO with a subtitle")
    func appIdentity() {
        let info = AppInfo.make(infoDictionary: nil)
        #expect(info.name == "ARNOMEMO")
        #expect(!info.subtitle.isEmpty)
    }

    @Test("Version falls back when Info.plist values are missing or empty")
    func versionFallback() {
        let missing = AppInfo.make(infoDictionary: nil)
        #expect(missing.version == AppInfo.fallbackVersion)
        #expect(missing.build == AppInfo.fallbackBuild)

        let empty = AppInfo.make(infoDictionary: ["CFBundleShortVersionString": "", "CFBundleVersion": ""])
        #expect(empty.versionDescription == "0.1.0 (1)")
    }

    @Test("Version is read from Info.plist values")
    func versionFromInfoPlist() {
        let info = AppInfo.make(infoDictionary: ["CFBundleShortVersionString": "2.3.4", "CFBundleVersion": "56"])
        #expect(info.versionDescription == "2.3.4 (56)")
    }

    @Test("Running bundle exposes a marketing version")
    func runningBundleVersion() {
        let info = AppInfo.current
        #expect(!info.version.isEmpty)
        #expect(!info.build.isEmpty)
    }

    @Test("Roadmap has 12 milestones and 48 prompts")
    func roadmapShape() {
        #expect(Roadmap.milestones.count == 12)
        #expect(Roadmap.totalPrompts == 48)
        #expect(Roadmap.milestones.map(\.number) == Array(0...11))
        let allPrompts = Roadmap.milestones.flatMap(\.promptCodes)
        #expect(Set(allPrompts).count == 48)
        #expect(allPrompts.first == "M00-P01")
        #expect(allPrompts.last == "M11-P04")
    }

    @Test("MVP target is M08 and current step is M00-P02")
    func milestoneTargets() {
        #expect(Roadmap.mvp.code == "M08")
        #expect(Roadmap.current.code == "M00")
        let info = AppInfo.make(infoDictionary: nil)
        #expect(info.milestone == Roadmap.current)
        #expect(info.promptCode == "M00-P02")
        #expect(Roadmap.current.promptCodes.contains(info.promptCode))
    }

    @Test("Offline policy forbids networking and remote services")
    func offlinePolicy() {
        #expect(OfflinePolicy.allowsNetworking == false)
        #expect(OfflinePolicy.allowsRemoteServices == false)
    }

    @Test("Development screen can be constructed")
    @MainActor
    func developmentScreenBuilds() {
        let screen = DevelopmentScreen(info: .make(infoDictionary: nil))
        _ = screen.body
    }
}
