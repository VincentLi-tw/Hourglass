// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Hourglass",
    platforms: [.macOS(.v15)],
    targets: [
        .target(name: "HourglassCore"),
        .executableTarget(name: "Hourglass", dependencies: ["HourglassCore"]),
        .executableTarget(name: "HourglassChecks", dependencies: ["HourglassCore"], path: "Tests/HourglassChecks"),
    ],
    swiftLanguageModes: [.v5]
)
