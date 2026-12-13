import ArnomemoDiagnostics
import ArnomemoDomain
import ArnomemoPersistence
import ArnomemoScheduling
import ArnomemoTemplates
import ArnomemoCharacters
import ArnomemoAnimation
import ArnomemoPhotos

/// The platform-independent modules linked into the app, with their allowed
/// dependencies. App-side layers (Platform Integration, UI) are listed in
/// Documentation/ARCHITECTURE.md; they are the only code allowed to import
/// SwiftUI, SpriteKit, SwiftData or other platform frameworks.
enum ArchitectureManifest {
    struct Module: Hashable {
        let name: String
        let dependencies: [String]
    }

    static let modules: [Module] = [
        DiagnosticsModule.descriptor,
        DomainModule.descriptor,
        PersistenceModule.descriptor,
        SchedulingModule.descriptor,
        TemplatesModule.descriptor,
        CharactersModule.descriptor,
        AnimationModule.descriptor,
        PhotosModule.descriptor,
    ].map { Module(name: $0.name, dependencies: $0.dependencies) }

    /// Module names in an order where every module follows its dependencies,
    /// or `nil` if the graph has a cycle or an unknown dependency.
    static func dependencyOrder(of modules: [Module] = modules) -> [String]? {
        let byName = Dictionary(uniqueKeysWithValues: modules.map { ($0.name, $0) })
        var ordered: [String] = []
        var remaining = modules
        while !remaining.isEmpty {
            guard let index = remaining.firstIndex(where: { module in
                module.dependencies.allSatisfy { ordered.contains($0) }
            }) else { return nil }
            let next = remaining.remove(at: index)
            guard next.dependencies.allSatisfy({ byName[$0] != nil }) else { return nil }
            ordered.append(next.name)
        }
        return ordered
    }
}
