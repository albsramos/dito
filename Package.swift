// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Dito",
    platforms: [.macOS(.v14)],
    dependencies: [
        // Speech recognition only: no text-to-speech, no speaker detection.
        .package(url: "https://github.com/FluidInference/FluidAudio.git", exact: "0.18.8", traits: [])
    ],
    targets: [
        .target(name: "DitoKit", dependencies: [.product(name: "FluidAudio", package: "FluidAudio")]),
        .executableTarget(name: "Dito", dependencies: ["DitoKit"]),
        .testTarget(name: "DitoKitTests", dependencies: ["DitoKit"]),
    ],
    swiftLanguageModes: [.v5]
)
