import Foundation

/// Names a module and the modules it may depend on. Every ArnomemoKit module
/// publishes one, so the app and the tests can check the dependency graph.
public struct ModuleDescriptor: Hashable, Sendable {
    public let name: String
    public let dependencies: [String]

    public init(name: String, dependencies: [String]) {
        self.name = name
        self.dependencies = dependencies
    }
}

public enum DomainModule {
    public static let descriptor = ModuleDescriptor(name: "Domain", dependencies: [])
}
