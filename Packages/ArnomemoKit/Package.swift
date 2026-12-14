// swift-tools-version: 6.0
// ArnomemoKit: platform-independent modules of ARNOMEMO.
// Rules: Foundation only, no third-party dependencies, no networking.
// Allowed dependency directions are documented in Documentation/ARCHITECTURE.md
// and enforced by Scripts/verify_foundation.py.
import PackageDescription

let package = Package(
    name: "ArnomemoKit",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(
            name: "ArnomemoKit",
            targets: [
                "ArnomemoDiagnostics",
                "ArnomemoDomain",
                "ArnomemoPersistence",
                "ArnomemoScheduling",
                "ArnomemoTemplates",
                "ArnomemoCharacters",
                "ArnomemoAnimation",
                "ArnomemoPhotos",
            ]
        ),
        .library(name: "ArnomemoTestSupport", targets: ["ArnomemoTestSupport"]),
    ],
    targets: [
        .target(name: "ArnomemoDiagnostics"),
        .target(name: "ArnomemoDomain", dependencies: ["ArnomemoDiagnostics"]),
        .target(name: "ArnomemoPersistence", dependencies: ["ArnomemoDiagnostics", "ArnomemoDomain"]),
        .target(name: "ArnomemoScheduling", dependencies: ["ArnomemoDiagnostics", "ArnomemoDomain", "ArnomemoPersistence"]),
        .target(name: "ArnomemoTemplates", dependencies: ["ArnomemoDiagnostics", "ArnomemoDomain"]),
        .target(name: "ArnomemoCharacters", dependencies: ["ArnomemoDiagnostics", "ArnomemoDomain"]),
        .target(name: "ArnomemoAnimation", dependencies: ["ArnomemoDiagnostics", "ArnomemoDomain", "ArnomemoTemplates"]),
        .target(name: "ArnomemoPhotos", dependencies: ["ArnomemoDiagnostics", "ArnomemoDomain"]),
        .target(
            name: "ArnomemoTestSupport",
            dependencies: [
                "ArnomemoDiagnostics", "ArnomemoDomain", "ArnomemoPersistence", "ArnomemoScheduling",
                "ArnomemoTemplates", "ArnomemoCharacters", "ArnomemoAnimation", "ArnomemoPhotos",
            ]
        ),
        .testTarget(name: "ArnomemoDiagnosticsTests", dependencies: ["ArnomemoDiagnostics"]),
        .testTarget(name: "ArnomemoDomainTests", dependencies: ["ArnomemoDomain"]),
        .testTarget(name: "ArnomemoPhotosTests", dependencies: ["ArnomemoPhotos"]),
        .testTarget(name: "ArnomemoCharactersTests", dependencies: ["ArnomemoCharacters"]),
        .testTarget(name: "ArnomemoContractTests", dependencies: ["ArnomemoTestSupport"]),
    ],
    swiftLanguageModes: [.v6]
)
