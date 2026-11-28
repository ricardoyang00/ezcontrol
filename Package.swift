// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "EZControl",
    platforms: [.macOS(.v13)],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.10.1"),
    ],
    targets: [
        .target(name: "EZControlCore"),
        .executableTarget(
            name: "EZControl",
            dependencies: ["EZControlCore", .product(name: "Sparkle", package: "Sparkle")],
            // Sparkle.framework is copied into EZControl.app/Contents/Frameworks by scripts/build-app.sh.
            linkerSettings: [.unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"])]
        ),
        .testTarget(name: "EZControlCoreTests", dependencies: ["EZControlCore"]),
    ],
    swiftLanguageModes: [.v6]
)
