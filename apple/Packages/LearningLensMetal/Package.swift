// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "LearningLensMetal",
    platforms: [
        .iOS(.v18),
        .macOS(.v15)
    ],
    products: [
        .library(name: "LearningLensMetal", targets: ["LearningLensMetal"])
    ],
    dependencies: [
        .package(path: "../LearningLensCore")
    ],
    targets: [
        .target(
            name: "LearningLensMetal",
            dependencies: ["LearningLensCore"]
        ),
        .testTarget(
            name: "LearningLensMetalTests",
            dependencies: ["LearningLensMetal", "LearningLensCore"]
        )
    ],
    swiftLanguageModes: [.v6]
)
