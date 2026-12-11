import Testing
@testable import ARNOMEMO

/// Verifies on iOS and macOS that ArnomemoKit is linked into the app and
/// that the module graph matches the documented dependency directions.
@Suite("M00-P02 architecture")
struct ArchitectureTests {
    @Test("All six platform-independent modules are linked")
    func modulesLinked() {
        #expect(ArchitectureManifest.modules.map(\.name) ==
                ["Domain", "Persistence", "Scheduling", "Templates", "Characters", "Animation"])
    }

    @Test("Domain depends on nothing; every module depends on Domain")
    func domainIsTheRoot() {
        let modules = Dictionary(uniqueKeysWithValues: ArchitectureManifest.modules.map { ($0.name, $0.dependencies) })
        #expect(modules["Domain"] == [])
        for (name, dependencies) in modules where name != "Domain" {
            #expect(dependencies.contains("Domain"), "\(name) must depend on Domain")
        }
    }

    @Test("Dependency directions match ARCHITECTURE.md")
    func documentedDirections() {
        let modules = Dictionary(uniqueKeysWithValues: ArchitectureManifest.modules.map { ($0.name, Set($0.dependencies)) })
        #expect(modules["Persistence"] == ["Domain"])
        #expect(modules["Scheduling"] == ["Domain", "Persistence"])
        #expect(modules["Templates"] == ["Domain"])
        #expect(modules["Characters"] == ["Domain"])
        #expect(modules["Animation"] == ["Domain", "Templates"])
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
