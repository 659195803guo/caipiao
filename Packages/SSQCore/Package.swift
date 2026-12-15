// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SSQCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "SSQCore",
            targets: ["SSQCore"]
        ),
        .executable(
            name: "SSQCoreRunner",
            targets: ["SSQCoreRunner"]
        )
    ],
    targets: [
        .target(
            name: "SSQCore",
            swiftSettings: [
                .swiftLanguageMode(.v6)
            ]
        ),
        .executableTarget(
            name: "SSQCoreRunner",
            dependencies: ["SSQCore"],
            swiftSettings: [
                .swiftLanguageMode(.v6)
            ]
        ),
        .testTarget(
            name: "SSQCoreTests",
            dependencies: ["SSQCore"],
            swiftSettings: [
                .swiftLanguageMode(.v6)
            ]
        )
    ]
)
