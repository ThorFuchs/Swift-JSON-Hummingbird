// SPDX-License-Identifier: Apache-2.0
import Benchmark
import Foundation
import Hummingbird
import JSONHummingbird
import Logging
import Synchronization

// Compares Hummingbird's default JSON coder (Foundation JSONEncoder/JSONDecoder with
// ISO-8601 dates, as RequestContext provides them) with JSONHummingbirdCoder, both
// called through Hummingbird's ResponseEncoder/RequestDecoder protocols.
// Names: "coder.<operation>-<fixture>.<coder>".
// BENCHMARK_MODE=counts (default): malloc counts only, deterministic enough to gate PRs on shared
// runners (instruction counts vary there). time: wall clock, informative. smoke: each once.

struct Item: Codable, Equatable, Sendable {
    let id: Int
    let name: String
    let price: Double
    let tags: [String]
}

private func makeItem(_ index: Int = 1) -> Item {
    Item(id: index, name: "Widget \(index)", price: Double(index * 100 + 99) / 100, tags: ["a", "b", "c"])
}

struct BenchmarkContextSource: RequestContextSource {
    let logger = Logger(label: "JSONHummingbirdBenchmarks")
}

struct BenchmarkContext: RequestContext {
    typealias Source = BenchmarkContextSource
    var coreContext: CoreRequestContextStorage
    init(source: BenchmarkContextSource) { coreContext = .init(source: source) }
}

private struct Coder: Sendable {
    let id: String
    let encoder: any ResponseEncoder & Sendable
    let decoder: any RequestDecoder & Sendable
}

private let coders: [Coder] = {
    // Hummingbird 2's default requestDecoder/responseEncoder.
    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .iso8601
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    return [
        Coder(id: "hummingbird-default", encoder: encoder, decoder: decoder),
        Coder(id: "jsonhummingbird", encoder: JSONHummingbirdCoder(), decoder: JSONHummingbirdCoder()),
    ]
}()

/// Collects a response body so the round-trip check can read it.
final class Collected: Sendable {
    let bytes = Mutex(ByteBuffer())
}

struct CollectingWriter: ResponseBodyWriter {
    let target: Collected
    mutating func write(_ buffer: ByteBuffer) async throws {
        var buffer = buffer
        target.bytes.withLock { _ = $0.writeBuffer(&buffer) }
    }
    consuming func finish(_ trailingHeaders: HTTPFields?) async throws {}
}

private let context = BenchmarkContext(source: .init())
private let head = HTTPRequest(method: .post, scheme: "http", authority: "localhost", path: "/")

private func request(_ bytes: Data) -> Request {
    Request(head: head, body: .init(buffer: ByteBuffer(bytes: bytes)))
}

private func configure() {
    let mode = ProcessInfo.processInfo.environment["BENCHMARK_MODE"] ?? "counts"
    switch mode {
    case "counts":
        Benchmark.defaultConfiguration = .init(
            metrics: [.mallocCountTotal], warmupIterations: 3, scalingFactor: .one,
            maxDuration: .seconds(2), maxIterations: 500,
            thresholds: [.mallocCountTotal: .init(relative: [.p90: 2])])
    case "time":
        Benchmark.defaultConfiguration = .init(
            metrics: [.wallClock, .throughput], warmupIterations: 5, scalingFactor: .one,
            maxDuration: .seconds(3), maxIterations: 5_000)
    case "smoke":
        Benchmark.defaultConfiguration = .init(
            metrics: [.wallClock], warmupIterations: 0, scalingFactor: .one, maxDuration: .seconds(1), maxIterations: 1)
    default:
        preconditionFailure("Unknown BENCHMARK_MODE '\(mode)'; use counts, time or smoke.")
    }
}

private func register<T: Codable & Equatable & Sendable>(_ fixture: String, _ value: T) {
    let canonical = try! JSONEncoder().encode(value)
    for coder in coders {
        Benchmark("coder.encode-\(fixture).\(coder.id)") { benchmark in
            // Correctness first: the response must decode back to the value before timing.
            let check = try coder.encoder.encode(value, from: request(Data()), context: context)
            let collected = Collected()
            try await check.body.write(CollectingWriter(target: collected))
            let bytes = collected.bytes.withLock { Data($0.readableBytesView) }
            let reread = try JSONDecoder().decode(T.self, from: bytes)
            precondition(reread == value, "\(coder.id) encode mismatch")
            benchmark.startMeasurement()
            for _ in benchmark.scaledIterations {
                blackHole(try coder.encoder.encode(value, from: request(Data()), context: context))
            }
        }
        Benchmark("coder.decode-\(fixture).\(coder.id)") { benchmark in
            let decoded = try await coder.decoder.decode(T.self, from: request(canonical), context: context)
            precondition(decoded == value, "\(coder.id) decode mismatch")
            benchmark.startMeasurement()
            for _ in benchmark.scaledIterations {
                blackHole(try await coder.decoder.decode(T.self, from: request(canonical), context: context))
            }
        }
    }
}

let benchmarks: @Sendable () -> Void = {
    configure()
    register("single-item", makeItem())
    register("array-of-100", (1...100).map(makeItem))
}
