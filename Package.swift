// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "DockStop",
    platforms: [.macOS(.v13)],
    products: [.library(name: "DockStopCore", targets: ["DockStopCore"])],
    targets: [
        .target(name: "DockStopCore"),
        .testTarget(name: "DockStopCoreTests", dependencies: ["DockStopCore"])
    ]
)
