// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "VerseLock",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "VerseLockCore"),
        .executableTarget(name: "VerseLock", dependencies: ["VerseLockCore"]),
        .testTarget(name: "VerseLockCoreTests", dependencies: ["VerseLockCore"]),
    ]
)
