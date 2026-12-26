// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "EventIntelligenceNetwork",
    platforms: [
        .iOS(.v18),
        .macOS(.v15)
    ],
    products: [
        .library(
            name: "EventIntelligenceNetwork",
            targets: ["EventIntelligenceNetwork"]
        ),
        .executable(
            name: "EventIntelligenceNetworkApp",
            targets: ["EventIntelligenceNetworkApp"]
        ),
        .executable(
            name: "HackerNewsLiveEvaluation",
            targets: ["HackerNewsLiveEvaluation"]
        )
    ],
    targets: [
        .target(name: "EventIntelligenceNetwork"),
        .executableTarget(
            name: "EventIntelligenceNetworkApp",
            dependencies: ["EventIntelligenceNetwork"]
        ),
        .executableTarget(
            name: "HackerNewsLiveEvaluation",
            dependencies: ["EventIntelligenceNetwork"]
        ),
        .testTarget(
            name: "EventIntelligenceNetworkTests",
            dependencies: ["EventIntelligenceNetwork"]
        )
    ]
)
