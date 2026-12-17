// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Pucho",
    platforms: [
        .macOS(.v14)
    ],
    targets: [
        .executableTarget(
            name: "Pucho",
            path: "Sources/Pucho"
        )
    ]
)
