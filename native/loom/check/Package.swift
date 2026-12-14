// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "OrcaLoomCheck",
    dependencies: [
        .package(
            url: "https://github.com/TelegramMessenger/Loom.git",
            revision: "807243a9130147713cc12ff1c9c9e2dcf3e2a189"
        )
    ],
    targets: [
        .executableTarget(
            name: "orca-loom-check",
            dependencies: [
                .product(name: "LoomCompiler", package: "Loom")
            ],
            path: "Sources"
        )
    ]
)
