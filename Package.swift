// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ClipMac",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "ClipMac", targets: ["ClipMac"])
    ],
    targets: [
        .target(
            name: "ClipMacCore",
            path: "Sources/ClipMacCore"
        ),
        .executableTarget(
            name: "ClipMac",
            dependencies: ["ClipMacCore"],
            path: "Sources/ClipMac",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("Carbon"),
                .linkedFramework("ServiceManagement"),
                .linkedFramework("SwiftUI")
            ]
        ),
        .testTarget(
            name: "ClipMacTests",
            dependencies: ["ClipMacCore"],
            path: "Tests/ClipMacTests"
        )
    ]
)
