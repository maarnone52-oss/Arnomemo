import Testing
@testable import ARNOMEMO

/// Verifies on iOS and macOS that ArnomemoKit is linked into the app and
/// that the module graph matches the documented dependency directions.
@Suite("M00-P02 architecture")
struct ArchitectureTests {
    @Test("All eight platform-independent modules are linked")
    func modulesLinked() {
        #expect(ArchitectureManifest.modules.map(\.name) ==
                ["Diagnostics", "Domain", "Persistence", "Scheduling", "Templates", "Characters", "Animation", "Photos"])
    }

    @Test("Diagnostics is the root; Domain sits on it; every feature module depends on both")
    func rootModules() {
        let modules = Dictionary(uniqueKeysWithValues: ArchitectureManifest.modules.map { ($0.name, $0.dependencies) })
        #expect(modules["Diagnostics"] == [])
        #expect(modules["Domain"] == ["Diagnostics"])
        for (name, dependencies) in modules where name != "Diagnostics" && name != "Domain" {
            #expect(dependencies.contains("Diagnostics"), "\(name) must depend on Diagnostics")
            #expect(dependencies.contains("Domain"), "\(name) must depend on Domain")
        }
    }

    @Test("Dependency directions match ARCHITECTURE.md")
    func documentedDirections() {
        let modules = Dictionary(uniqueKeysWithValues: ArchitectureManifest.modules.map { ($0.name, Set($0.dependencies)) })
        #expect(modules["Persistence"] == ["Diagnostics", "Domain"])
        #expect(modules["Scheduling"] == ["Diagnostics", "Domain", "Persistence"])
        #expect(modules["Templates"] == ["Diagnostics", "Domain"])
        #expect(modules["Characters"] == ["Diagnostics", "Domain"])
        #expect(modules["Animation"] == ["Diagnostics", "Domain", "Templates"])
        #expect(modules["Photos"] == ["Diagnostics", "Domain"])
    }

    @Test("The module graph is acyclic")
    func acyclic() {
        #expect(ArchitectureManifest.dependencyOrder() != nil)
    }

    @Test("A cycle is detected")
    func cycleDetected() {
        let cyclic = [
            ArchitectureManifest.Module(name: "A", dependencies: ["B"]),
            ArchitectureManifest.Module(name: "B", dependencies: ["A"]),
        ]
        #expect(ArchitectureManifest.dependencyOrder(of: cyclic) == nil)
    }
}
