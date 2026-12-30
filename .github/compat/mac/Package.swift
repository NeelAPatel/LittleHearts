// swift-tools-version: 5.9
import PackageDescription
let package = Package(
    name: "CompatibilityPeer",
    platforms: [.macOS("26.0")],
    targets: [
        .target(name: "LittleHeartsCore", path: "Sources/CoupleCore"),
        .executableTarget(name: "Peer", dependencies: ["LittleHeartsCore"], path: "Peer")
    ]
)
