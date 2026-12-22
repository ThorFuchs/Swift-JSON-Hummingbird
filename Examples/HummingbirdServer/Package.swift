// swift-tools-version: 6.2
// SPDX-License-Identifier: Apache-2.0
import PackageDescription

let package = Package(
    name: "JSONHummingbirdExample",
    platforms: [.macOS(.v15)],
    dependencies: [
        .package(path: "../.."),
        .package(url: "https://github.com/hummingbird-project/hummingbird.git", from: "2.29.0"),
        .package(url: "https://github.com/ThorFuchs/Swift-JSON.git", from: "2.0.0"),
    ],
    targets: [
        .executableTarget(name: "HummingbirdJSONExample", dependencies: [
            .product(name: "JSONHummingbird", package: "Swift-JSON-Hummingbird"),
            .product(name: "JSON", package: "Swift-JSON"),
            .product(name: "Hummingbird", package: "hummingbird"),
        ]),
        // The program under "Get started" on the documentation website.
        .executableTarget(name: "QuickStart", dependencies: [
            .product(name: "JSONHummingbird", package: "Swift-JSON-Hummingbird"),
            .product(name: "Hummingbird", package: "hummingbird"),
        ]),
    ],
    swiftLanguageModes: [.v6]
)
