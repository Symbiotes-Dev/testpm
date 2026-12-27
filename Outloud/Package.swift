// swift-tools-version:5.9
import PackageDescription

// OutloudCore has no UI and builds anywhere. The app itself needs macOS.
var targets: [Target] = [
    .target(name: "OutloudCore"),
    .testTarget(name: "OutloudCoreTests", dependencies: ["OutloudCore"]),
]
#if os(macOS)
targets.append(.executableTarget(name: "Outloud", dependencies: ["OutloudCore"]))
#endif

let package = Package(name: "Outloud", platforms: [.macOS(.v13)], targets: targets)
