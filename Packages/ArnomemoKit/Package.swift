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
                "ArnomemoDomain",
                "ArnomemoPersistence",
                "ArnomemoScheduling",
                "ArnomemoTemplates",
                "ArnomemoCharacters",
                "ArnomemoAnimation",
            ]
        ),
        .library(name: "ArnomemoTestSupport", targets: ["ArnomemoTestSupport"]),
    ],
    targets: [
        .target(name: "ArnomemoDomain"),
        .target(name: "ArnomemoPersistence", dependencies: ["ArnomemoDomain"]),
        .target(name: "ArnomemoScheduling", dependencies: ["ArnomemoDomain", "ArnomemoPersistence"]),
        .target(name: "ArnomemoTemplates", dependencies: ["ArnomemoDomain"]),
        .target(name: "ArnomemoCharacters", dependencies: ["ArnomemoDomain"]),
        .target(name: "ArnomemoAnimation", dependencies: ["ArnomemoDomain", "ArnomemoTemplates"]),
        .target(
            name: "ArnomemoTestSupport",
            dependencies: [
                "ArnomemoDomain", "ArnomemoPersistence", "ArnomemoScheduling",
                "ArnomemoTemplates", "ArnomemoCharacters", "ArnomemoAnimation",
            ]
        ),
        .testTarget(name: "ArnomemoDomainTests", dependencies: ["ArnomemoDomain"]),
        .testTarget(name: "ArnomemoContractTests", dependencies: ["ArnomemoTestSupport"]),
    ],
    swiftLanguageModes: [.v6]
)
