// swift-tools-version: 5.9
import PackageDescription
let package = Package(
    name: "LittleHearts",
    platforms: [.macOS("26.0")],
    products: [
        .library(name: "LittleHeartsCore", targets: ["LittleHeartsCore"]),
        .executable(name: "LittleHearts", targets: ["LittleHearts"])
    ],
    dependencies: [.package(url: "https://github.com/sparkle-project/Sparkle", exact: "2.11.1")],
    targets: [
        .target(name: "LittleHeartsCore", path: "Sources/CoupleCore"),
        .executableTarget(name: "LittleHearts", dependencies: ["LittleHeartsCore", .product(name: "Sparkle", package: "Sparkle")],
            path: "Sources/CoupleApp"),
        .testTarget(name: "LittleHeartsCoreTests", dependencies: ["LittleHeartsCore"], path: "Tests/CoupleCoreTests")
    ]
)
