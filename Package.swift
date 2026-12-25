// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Eyeballs",
    platforms: [.macOS(.v26)],
    dependencies: [
        // Updates. Pinned: raise it on purpose, and run tools/test_update.sh after.
        .package(url: "https://github.com/sparkle-project/Sparkle", exact: "2.10.1"),
    ],
    targets: [
        // Rules and data logic with no SwiftUI, so tests run without the app.
        .target(name: "EyeballsKit"),
        .executableTarget(
            name: "Eyeballs",
            dependencies: ["EyeballsKit", .product(name: "Sparkle", package: "Sparkle")],
            // App code runs on the main thread unless you say otherwise.
            swiftSettings: [.defaultIsolation(MainActor.self)],
            // Sparkle.framework lives in Contents/Frameworks of the app.
            linkerSettings: [.unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"])]
        ),
        .testTarget(name: "EyeballsKitTests", dependencies: ["EyeballsKit"]),
    ]
)
