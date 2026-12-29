// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "safeKey",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "SafeKeyDomain"),
        .target(name: "SafeKeySecurity", dependencies: ["SafeKeyDomain"]),
        .executableTarget(name: "safeKey", dependencies: ["SafeKeyDomain", "SafeKeySecurity"]),
        .testTarget(name: "SafeKeyDomainTests", dependencies: ["SafeKeyDomain"]),
        .testTarget(name: "SafeKeySecurityTests", dependencies: ["SafeKeySecurity"]),
        .testTarget(name: "SafeKeyIntegrationTests", dependencies: ["safeKey"]),
    ]
)
