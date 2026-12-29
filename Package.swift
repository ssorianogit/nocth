// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "Nocth",
    platforms: [.macOS(.v15)],
    targets: [
        .executableTarget(name: "Nocth", path: "Sources/Nocth")
    ],
    swiftLanguageModes: [.v5]
)
