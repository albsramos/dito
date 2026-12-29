// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Dito",
    platforms: [.macOS(.v14), .iOS(.v18)],
    products: [
        .executable(name: "Dito", targets: ["Dito"]),
        // The iPhone app in ios/ uses this.
        .library(name: "DitoKit", targets: ["DitoKit"]),
    ],
    dependencies: [
        // Speech recognition only: no text-to-speech, no speaker detection.
        // The exact commit of version 0.18.8. A version tag can be moved to other code; a commit can't.
        .package(
            url: "https://github.com/FluidInference/FluidAudio.git",
            revision: "7e73ea3099706a21cf06e478c4440d1e9cdd0830", traits: [])
    ],
    targets: [
        .target(name: "DitoKit", dependencies: [.product(name: "FluidAudio", package: "FluidAudio")]),
        .executableTarget(name: "Dito", dependencies: ["DitoKit"]),
        .testTarget(name: "DitoKitTests", dependencies: ["DitoKit"]),
    ],
    swiftLanguageModes: [.v5]
)
