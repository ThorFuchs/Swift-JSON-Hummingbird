<h1 align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="Documentation/Identity/dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="Documentation/Identity/light.svg">
    <img alt="Swift JSON Hummingbird" src="Documentation/Identity/light.png" width="100%">
  </picture>
</h1>

[![CI](https://github.com/ThorFuchs/Swift-JSON-Hummingbird/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/ThorFuchs/Swift-JSON-Hummingbird/actions/workflows/ci.yml)
[![Documentation](https://github.com/ThorFuchs/Swift-JSON-Hummingbird/actions/workflows/docs.yml/badge.svg?branch=main)](https://thorfuchs.github.io/Swift-JSON-Hummingbird/)
[![Release](https://img.shields.io/github/v/release/ThorFuchs/Swift-JSON-Hummingbird?sort=semver)](https://github.com/ThorFuchs/Swift-JSON-Hummingbird/releases/latest)
[![Swift 6.2+](https://img.shields.io/badge/Swift-6.2%2B-F05138?logo=swift&logoColor=white)](#requirements)
[![Hummingbird 2](https://img.shields.io/badge/Hummingbird-2-555)](https://github.com/hummingbird-project/hummingbird)
[![Linux | macOS 15+](https://img.shields.io/badge/platforms-Linux%20%7C%20macOS%2015%2B-555)](#requirements)
[![License: Apache-2.0](https://img.shields.io/badge/license-Apache--2.0-blue)](LICENSE)

**Exact, strict JSON for [Hummingbird 2](https://github.com/hummingbird-project/hummingbird), built on [Swift-JSON](https://github.com/ThorFuchs/Swift-JSON).**

`JSONHummingbird` replaces Hummingbird's Foundation JSON coder for the routes you choose. Numbers keep every digit, Unicode keys keep their identity, duplicate keys are rejected, every stage has finite limits, and request bodies can be checked against an offline JSON Schema. Rejected bodies get a 400, 413 or 422, never a 500.

[Website](https://thorfuchs.github.io/Swift-JSON-Hummingbird/) · [Quick start](#quick-start) · [API reference](https://thorfuchs.github.io/Swift-JSON-Hummingbird/documentation/jsonhummingbird/) · [Example server](Examples/HummingbirdServer) · [Changelog](CHANGELOG.md)

## Why

Hummingbird's default coder is Foundation's `JSONDecoder`. It is fast, but it turns every number into a Swift number type and quietly drops what a Swift dictionary cannot hold:

| Request body | Foundation `JSONDecoder` (Hummingbird's default) | `JSONHummingbird` |
|---|---|---|
| `{"a":1,"a":2}` | accepted, the second value silently dropped | `400 Bad Request` |
| `{"é":1,"e\u0301":2}` into `[String: Int]` | accepted, one key silently dropped | `400 Bad Request`; the exact path keeps both keys |
| `{"id":9007199254740993}` into a `Double` | silently rounded to `9007199254740992` | exact `9007199254740993` on the exact path |
| `{"price":0.10}` into a `Double` | nearest `Double` | exactly `0.10` on the exact path |

Checked on Linux with Swift 6.4.4. A `Codable` model with a `Double` property still gets the nearest `Double` with either coder; the exact path is `request.parseExactJSON(context:)`.

Use it where exact numbers or schema validation matter: money, identifiers, signed or forwarded payloads, public APIs. Hummingbird's default coder stays the faster choice for everything else (see [Performance](#performance)).

## Quick start

```swift
// Package.swift
.package(url: "https://github.com/ThorFuchs/Swift-JSON-Hummingbird.git", from: "1.0.0"),

// target dependencies
.product(name: "JSONHummingbird", package: "Swift-JSON-Hummingbird"),
```

```swift
import Hummingbird
import JSONHummingbird

struct Product: ResponseCodable {
    let name: String
    let price: Double
}

let router = Router(context: JSONHummingbirdRequestContext.self)

// Codable models, through Swift-JSON
router.post("products") { request, context -> Product in
    try await request.decode(as: Product.self, context: context)
}

// Exact values, no Codable
router.post("echo") { request, context -> JSONHummingbirdResponse in
    JSONHummingbirdResponse(try await request.parseExactJSON(context: context))
}

let app = Application(router: router)
try await app.runService()
```

## Features

### Typed models

Hummingbird takes its JSON coder from the request context. `JSONHummingbirdRequestContext` is a ready-made one. With your own context, return `JSONHummingbirdCoder` from `requestDecoder` and `responseEncoder`, with your own limits:

```swift
struct AppContext: RequestContext {
    static let codec = JSONHummingbirdCodec(parsing: .init(limits: .balanced))
    var coreContext: CoreRequestContextStorage
    init(source: ApplicationRequestContextSource) { coreContext = .init(source: source) }
    var requestDecoder: JSONHummingbirdCoder { .init(codec: Self.codec) }
    var responseEncoder: JSONHummingbirdCoder { .init(codec: Self.codec) }
}
```

The Swift type decides what fits. An integer out of range, `1e400` for a `Double`, or two keys that collapse into one Swift `String` are decoding errors, not silent changes. Dates are ISO-8601 by default, like Hummingbird's own coder.

### Exact values

`request.parseExactJSON(context:)` returns Swift-JSON's `JSON` value, and `JSONHummingbirdResponse` sends one back. Neither goes through `Codable`, `Double` or Foundation. Both work with any request context, including `BasicRequestContext`, so you can keep Hummingbird's coder and use the exact path only where you need it.

### JSON Schema validation

```swift
let schema = try JSONHummingbirdSchema(source: #"{"type":"object","required":["id","price"]}"#)

router.post("orders") { request, context -> JSONHummingbirdResponse in
    let value = try await request.parseExactJSON(context: context)
    try schema.requireValid(value)          // 422 when it does not match
    return JSONHummingbirdResponse(value)
}
```

Draft 2020-12, compiled once at startup, resolved offline: remote `$ref`s are never fetched. A mismatch (422) stays distinct from a validation failure such as an exceeded limit (500).

### Errors and status codes

| Problem | Status |
|---|---|
| Malformed JSON, duplicate keys, invalid UTF-8, a parser limit | 400 Bad Request |
| Body larger than the context's `maxUploadSize` (Hummingbird) or the parser's `inputBytes` limit | 413 Content Too Large |
| Body does not fit the requested model | 400 Bad Request |
| Body does not match the JSON Schema | 422 Unprocessable Content |

Error bodies use Hummingbird's `HTTPError` shape, `{"error":{"message":"Invalid JSON request body (duplicateKey)."}}`, and never contain request content or schema details. `JSONHummingbirdRequestError.failure` keeps Swift-JSON's full failure for your own policy.

### Limits

Hummingbird collects at most `maxUploadSize` (2 MiB by default). Swift-JSON then applies finite limits with a separate budget for parsing, model conversion, writing and schema validation, all configured through `JSONHummingbirdCodec` and `JSONSchemaOptions`. These are logical limits, not CPU-time or memory guarantees. The adapter never logs request bodies.

## Documentation

The [website](https://thorfuchs.github.io/Swift-JSON-Hummingbird/) has a quick start, requests with their real answers, six guides and the [API reference](https://thorfuchs.github.io/Swift-JSON-Hummingbird/documentation/jsonhummingbird/). It documents the latest release. Build it locally with `Scripts/build_site.py`; see [Documentation/Site](Documentation/Site/README.md).

## Example

[`Examples/HummingbirdServer`](Examples/HummingbirdServer) is a small server with typed, exact and schema-validated routes:

```sh
cd Examples/HummingbirdServer
swift run HummingbirdJSONExample      # 127.0.0.1:8080, set JSONHUMMINGBIRD_PORT to change
curl -X POST -H 'content-type: application/json' \
     --data '{"id":9007199254740993}' localhost:8080/echo
```

## Requirements

| | |
|---|---|
| Swift | 6.2 or later, Swift 6 language mode |
| Linux | Primary platform (x86_64, arm64), tested in CI |
| macOS | 15 or later (Swift-JSON's minimum), built in CI |
| Swift-JSON | 2.0.0 or later 2.x |
| Hummingbird | 2.29.0 or later 2.x |

iOS, tvOS, watchOS and visionOS are out of scope: this is a server package. The adapter enables none of Hummingbird's optional package traits; your application's own Hummingbird dependency decides which ones are on.

## Performance

[`Benchmarks`](Benchmarks) compares Hummingbird's default JSON coder with `JSONHummingbirdCoder` through Hummingbird's `RequestDecoder` and `ResponseEncoder` protocols. On a local Linux x86_64 run on 2026-12-21 (Swift 6.4.4, Swift-JSON 2.0.0, Hummingbird 2.29.0), Hummingbird's default coder was about 1.6 to 2.3 times faster (median wall clock) and made 1.6 to 3.5 times fewer allocations. With Swift-JSON 1.13.0 the gap was 5 to 19 times in speed and 3 to 12 times in allocations. CI fails a pull request that adds allocations.

| Benchmark | Default coder | `JSONHummingbirdCoder` |
|---|---|---|
| decode, single item | 5.1 µs, 28 allocations | 9 µs, 60 allocations |
| decode, array of 100 | 356 µs, 1531 allocations | 579 µs, 2384 allocations |
| encode, single item | 3.7 µs, 15 allocations | 6.9 µs, 53 allocations |
| encode, array of 100 | 224 µs, 717 allocations | 505 µs, 1179 allocations |

## Versioning

The package follows [Semantic Versioning](https://semver.org). Its major version tracks the Hummingbird major: `1.x` is Hummingbird 2. `1.0.0` is the first release on Swift-JSON 2.0.0; earlier `1.0.0-beta.N` releases ran on Swift-JSON 1.x and the 2.0 beta ([ADR 0002](Documentation/Decisions/0002-release-lines.md)). Changes are listed in [CHANGELOG.md](CHANGELOG.md).

## The Swift JSON family

| Package | What it does | Links |
|---|---|---|
| **Swift JSON** | The engine: exact values, strict parsing, JSON Schema, JSON Patch, JSONPath, streaming and a command-line tool | [Site](https://thorfuchs.github.io/Swift-JSON/) · [Source](https://github.com/ThorFuchs/Swift-JSON) |
| **Swift JSON Macros** | `@JSONCodable` models without containers, and JSON and JSONPath literals checked while compiling | [Site](https://thorfuchs.github.io/Swift-JSON-Macros/) · [Source](https://github.com/ThorFuchs/Swift-JSON-Macros) |
| **Swift JSON Vapor** | Exact JSON requests, responses and schema validation for Vapor 5 and Vapor 4 | [Site](https://thorfuchs.github.io/Swift-JSON-Vapor/) · [Source](https://github.com/ThorFuchs/Swift-JSON-Vapor) |
| **Swift JSON Hummingbird** | Exact JSON requests, responses and schema validation for Hummingbird 2 | [Site](https://thorfuchs.github.io/Swift-JSON-Hummingbird/) · [Source](https://github.com/ThorFuchs/Swift-JSON-Hummingbird) |

[Hummingbird](https://github.com/hummingbird-project/hummingbird) is a separate project; this package is not affiliated with it.

## Contributing

```sh
swift build
swift test
Scripts/build_site.py      # website, examples and DocC; warnings are errors
```

See [CONTRIBUTING.md](CONTRIBUTING.md), the design decisions in [`Documentation/Decisions`](Documentation/Decisions) and [RELEASING.md](RELEASING.md). Questions and help: [SUPPORT.md](SUPPORT.md). Report vulnerabilities privately as described in [SECURITY.md](SECURITY.md). Everyone taking part follows the [code of conduct](CODE_OF_CONDUCT.md).

## License

Apache-2.0. See [LICENSE](LICENSE) and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
