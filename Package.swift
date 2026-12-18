// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "DockStay",
    platforms: [.macOS(.v13)],
    products: [.library(name: "DockStayCore", targets: ["DockStayCore"])],
    targets: [
        .target(name: "DockStayCore"),
        .testTarget(name: "DockStayCoreTests", dependencies: ["DockStayCore"])
    ]
)
