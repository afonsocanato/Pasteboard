// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Pasteboard",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "Pasteboard", path: "Sources/Pasteboard")
    ]
)
