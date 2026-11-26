// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "IsMarketOpen",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "IsMarketOpen",
            path: "Sources/IsMarketOpen"
        ),
        .testTarget(
            name: "IsMarketOpenTests",
            dependencies: ["IsMarketOpen"]
        )
    ]
)
