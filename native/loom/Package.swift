// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "OrcaLoom",
    products: [
        .library(name: "OrcaLoomCore", targets: ["OrcaLoomCore"]),
        .library(name: "OrcaLoomBridge", targets: ["OrcaLoomBridge"])
    ],
    targets: [
        .target(
            name: "OrcaLoomCore",
            path: "Sources/OrcaLoomCore"
        ),
        .target(
            name: "OrcaLoomBridge",
            dependencies: ["OrcaLoomCore"],
            path: "Sources/OrcaLoomBridge"
        ),
        .testTarget(
            name: "OrcaLoomCoreTests",
            dependencies: ["OrcaLoomCore", "OrcaLoomBridge"],
            path: "Tests/OrcaLoomCoreTests"
        )
    ]
)
