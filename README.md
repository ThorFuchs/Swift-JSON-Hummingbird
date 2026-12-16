# Swift-JSON-Hummingbird

**An opt-in JSON request decoder and response encoder for Hummingbird 2, built on [Swift-JSON](https://github.com/ThorFuchs/Swift-JSON).**

`JSONHummingbird` lets a Hummingbird application use Swift-JSON for `application/json` request and response bodies. It keeps decimal numbers exact, preserves Unicode key identity, rejects duplicate keys and enforces finite parsing and writing limits. It can also validate request bodies against an offline JSON Schema (Draft 2020-12).

It does not replace Hummingbird's default coder. You opt in per request context, and you can switch back at any time.

> **Status:** pre-release; the first tag will be `1.0.0-beta.1`. `1.0.0` follows once the adapter is on Swift-JSON 2.0. CI tests on Linux (x86_64, arm64) and builds on macOS with Swift 6.4, Swift-JSON 1.13.0 or later and Hummingbird 2.29.0 or later. The sibling package for Vapor is [Swift-JSON-Vapor](https://github.com/ThorFuchs/Swift-JSON-Vapor).

## Requirements

| | |
|---|---|
| Swift | 6.4, Swift 6 language mode |
| Linux | Primary platform (x86_64, arm64) |
| macOS | 15 or later (Swift-JSON's minimum) |
| Swift-JSON | 1.13.0 or later 1.x |
| Hummingbird | 2.29.0 or later 2.x |

iOS, tvOS, watchOS and visionOS are out of scope: this is a server package. The adapter enables none of Hummingbird's optional package traits; your application's own Hummingbird dependency decides which ones are on.

## Installation

```swift
.package(url: "https://github.com/ThorFuchs/Swift-JSON-Hummingbird.git", from: "1.0.0-beta.1"),
```

Then add the product to your target:

```swift
.product(name: "JSONHummingbird", package: "Swift-JSON-Hummingbird"),
```

## Use Swift-JSON for typed request and response bodies

Hummingbird picks its JSON coder through the request context. Use the ready-made context:

```swift
import Hummingbird
import JSONHummingbird

struct Product: ResponseCodable {
    let name: String
    let price: Double
}

let router = Router(context: JSONHummingbirdRequestContext.self)
router.post("products") { request, context -> Product in
    try await request.decode(as: Product.self, context: context)
}
let app = Application(router: router)
```

Or keep your own context and return the coder from it, with your own limits:

```swift
struct AppContext: RequestContext {
    static let codec = JSONHummingbirdCodec(parsing: .init(limits: .balanced))
    var coreContext: CoreRequestContextStorage
    init(source: ApplicationRequestContextSource) { coreContext = .init(source: source) }
    var requestDecoder: JSONHummingbirdCoder { .init(codec: Self.codec) }
    var responseEncoder: JSONHummingbirdCoder { .init(codec: Self.codec) }
}
```

Your `Codable` models then go through Swift-JSON. The Swift type you decode into decides which values fit: an integer outside the target type's range, a number that overflows `Double` (such as `1e400`) or two keys that collapse into the same Swift `String` are decoding errors. A `Double` or `Float` property gets the nearest binary value, as with any `Codable` decoder; use the exact path below when that is not acceptable.

## Work with exact JSON values

Routes that must not lose precision can skip `Codable` entirely. This works with any request context:

```swift
import JSON
import JSONHummingbird

router.post("echo") { request, context -> JSONHummingbirdResponse in
    let value: JSON = try await request.parseExactJSON(context: context)
    return JSONHummingbirdResponse(value)
}
```

## Validate against a JSON Schema

Compile the schema once at startup, then validate each request:

```swift
let schema = try JSONHummingbirdSchema(source: #"{"type":"object","required":["id","price"]}"#)

router.post("products/validated") { request, context -> JSONHummingbirdResponse in
    let value = try await request.parseExactJSON(context: context)
    try schema.requireValid(value)   // throws JSONHummingbirdSchemaError.invalid on a false verdict
    return JSONHummingbirdResponse(value)
}
```

A failed validation is a different error from a resource limit, a syntax error or cancellation, so your host can answer each with the right status code. Schemas are resolved offline; nothing is fetched from the network.

## Errors and status codes

A rejected request body reaches the client as a 4xx answer through Hummingbird's normal error handling, as it does with Hummingbird's default coder. The body has Hummingbird's `HTTPError` shape, `{"error":{"message":"…"}}`:

| Problem | Status |
|---|---|
| Malformed JSON, duplicate keys, invalid UTF-8, a parser limit | 400 Bad Request (`JSONHummingbirdRequestError`) |
| Body larger than the context's `maxUploadSize` | 413 Content Too Large (Hummingbird) |
| Body larger than the parser's `inputBytes` limit | 413 Content Too Large (`JSONHummingbirdRequestError`) |
| Body does not fit the requested model | 400 Bad Request (Hummingbird maps `DecodingError`) |
| Body fails the JSON Schema | 422 Unprocessable Content (`JSONHummingbirdSchemaError.invalid`) |

Error messages never contain the request body or schema details. Need a different policy? Catch `JSONHummingbirdRequestError` and inspect its `failure`, or add your own middleware.

## Limits

Body collection uses the context's `maxUploadSize` (Hummingbird's default is 2 MiB). Parsing, model conversion, writing and schema evaluation each have their own finite Swift-JSON limits, configured through `JSONHummingbirdCodec`. These are logical limits, not CPU-time or memory guarantees. Your application still owns authentication and logging; the adapter never logs request bodies.

## Example

[`Examples/HummingbirdServer`](Examples/HummingbirdServer) is a small Hummingbird 2 server with exact, typed and schema-validated routes. Run it from its directory:

```sh
cd Examples/HummingbirdServer
swift run HummingbirdJSONExample      # listens on 127.0.0.1:8080, set JSONHUMMINGBIRD_PORT to change
curl -X POST -H 'content-type: application/json' \
     --data '{"id":9007199254740993}' localhost:8080/echo
```

## Performance

The adapter is about exactness and validation, not speed. [`Benchmarks`](Benchmarks) compares Hummingbird's default JSON coder with `JSONHummingbirdCoder` through Hummingbird's `RequestDecoder` and `ResponseEncoder` protocols. On a local Linux run in December 2026 (Swift 6.4.4, Swift-JSON 1.13.0), Hummingbird's default coder was about 5 to 19 times faster and made 3 to 12 times fewer allocations. Choose this adapter when exact numbers or schema validation matter more than throughput. Swift-JSON 2.0 is being rebuilt for speed; the adapter will follow it.

## Versioning

The package follows [Semantic Versioning](https://semver.org). Its major version tracks the Hummingbird major, as [Swift-JSON-Vapor](https://github.com/ThorFuchs/Swift-JSON-Vapor) does for Vapor; see [ADR 0002](Documentation/Decisions/0002-release-lines.md). `1.x` is Hummingbird 2. Until the adapter has moved to Swift-JSON 2.0, releases are `1.0.0-beta.N`, and a new beta may break the API. Changes are listed in [CHANGELOG.md](CHANGELOG.md).

## Development

```sh
swift build
swift test
```

See [CONTRIBUTING.md](CONTRIBUTING.md). Report vulnerabilities privately as described in [SECURITY.md](SECURITY.md).

## License

Apache-2.0. See [LICENSE](LICENSE) and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
