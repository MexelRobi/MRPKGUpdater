// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "MRPKGUpdater",
    platforms: [
        .macOS(.v10_15)
    ],
    products: [
        .library(
            name: "MRPKGUpdater",
            targets: ["MRPKGUpdater"]),
    ],
    targets: [
        .target(
            name: "MRPKGUpdater",
            dependencies: []),
        .testTarget(
            name: "MRPKGUpdaterTests",
            dependencies: ["MRPKGUpdater"]),
    ]
)
