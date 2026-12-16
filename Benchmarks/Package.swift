// swift-tools-version: 6.4
// SPDX-License-Identifier: Apache-2.0
import PackageDescription

// Standalone benchmark package (same harness as Hummingbird's own Benchmarks/),
// so the JSONHummingbird library gains no dependency.
let package = Package(
    name: "swift-json-hummingbird-benchmarks",
    platforms: [.macOS(.v15)],
    dependencies: [
        .package(name: "Swift-JSON-Hummingbird", path: ".."),
        .package(url: "https://github.com/hummingbird-project/hummingbird.git", from: "2.29.0", traits: []),
        .package(url: "https://github.com/ordo-one/benchmark", exact: "1.43.4"),
    ],
    targets: [
        .executableTarget(
            name: "JSONHummingbirdBenchmarks",
            dependencies: [
                .product(name: "JSONHummingbird", package: "Swift-JSON-Hummingbird"),
                .product(name: "Hummingbird", package: "hummingbird"),
                .product(name: "Benchmark", package: "benchmark"),
            ],
            path: "JSONHummingbirdBenchmarks",
            plugins: [.plugin(name: "BenchmarkPlugin", package: "benchmark")]
        )
    ],
    swiftLanguageModes: [.v6]
)
