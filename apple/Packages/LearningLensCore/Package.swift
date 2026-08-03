// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "LearningLensCore",
    platforms: [
        .iOS(.v18),
        .macOS(.v15)
    ],
    products: [
        .library(name: "LearningLensCore", targets: ["LearningLensCore"])
    ],
    targets: [
        .target(name: "LearningLensCore"),
        .testTarget(
            name: "LearningLensCoreTests",
            dependencies: ["LearningLensCore"]
        )
    ],
    swiftLanguageModes: [.v6]
)
