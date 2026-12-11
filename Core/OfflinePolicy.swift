import Foundation

/// Permanent product constraints, kept in code so tests can guard them.
enum OfflinePolicy {
    /// ARNOMEMO never performs runtime networking.
    static let allowsNetworking = false
    /// No AI, ML, external APIs, backend, cloud or analytics.
    static let allowsRemoteServices = false

    static let summary = "Works fully offline. Your photos never leave this device."
}
