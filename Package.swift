// swift-tools-version: 6.2
// SPDX-License-Identifier: Apache-2.0
import PackageDescription

let package = Package(
    name: "Swift-JSON-Hummingbird",
    // Swift-JSON's floor is macOS 15; Hummingbird 2 needs macOS 14. Linux is the primary platform.
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "JSONHummingbird", targets: ["JSONHummingbird"]),
    ],
    dependencies: [
        .package(url: "https://github.com/ThorFuchs/Swift-JSON.git", from: "2.0.0-beta.1"),
        // The adapter needs none of Hummingbird's optional traits. Applications keep
        // Hummingbird's default traits through their own Hummingbird dependency.
        .package(url: "https://github.com/hummingbird-project/hummingbird.git", from: "2.29.0", traits: []),
    ],
    targets: [
        .target(name: "JSONHummingbird", dependencies: [
            .product(name: "JSON", package: "Swift-JSON"),
            .product(name: "JSONSchema", package: "Swift-JSON"),
            .product(name: "Hummingbird", package: "hummingbird"),
        ]),
        .testTarget(name: "JSONHummingbirdTests", dependencies: [
            "JSONHummingbird",
            .product(name: "JSON", package: "Swift-JSON"),
            .product(name: "JSONSchema", package: "Swift-JSON"),
            .product(name: "Hummingbird", package: "hummingbird"),
            .product(name: "HummingbirdTesting", package: "hummingbird"),
        ]),
    ],
    swiftLanguageModes: [.v6]
)
