// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "OrcaLoomHost",
    platforms: [
        .macOS("13.4")
    ],
    products: [
        .executable(name: "orca-loom", targets: ["orca-loom"])
    ],
    dependencies: [
        .package(path: ".."),
        .package(
            url: "https://github.com/TelegramMessenger/Loom.git",
            revision: "807243a9130147713cc12ff1c9c9e2dcf3e2a189"
        )
    ],
    targets: [
        .executableTarget(
            name: "orca-loom",
            dependencies: [
                .product(name: "OrcaLoomCore", package: "OrcaLoom"),
                .product(name: "OrcaLoomBridge", package: "OrcaLoom"),
                .product(name: "LoomCore", package: "Loom"),
                .product(name: "LoomCompiler", package: "Loom"),
                .product(name: "LoomUI", package: "Loom")
            ],
            path: "Sources/OrcaLoomApp",
            swiftSettings: [
                // NSWindow setup is not checked as main-actor code.
                .swiftLanguageMode(.v5)
            ]
        )
    ]
)
