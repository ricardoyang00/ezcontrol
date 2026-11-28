// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "EZControl",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "EZControlCore"),
        .executableTarget(name: "EZControl", dependencies: ["EZControlCore"]),
        .testTarget(name: "EZControlCoreTests", dependencies: ["EZControlCore"]),
    ],
    swiftLanguageModes: [.v6]
)
