# Typed and exact JSON

Choose between `Codable` models and exact JSON values per route.

## Typed models

Hummingbird decodes request bodies with the context's `requestDecoder` and encodes
`ResponseEncodable` results with its `responseEncoder`. Return ``JSONHummingbirdCoder``
from both, or use ``JSONHummingbirdRequestContext``:

```swift
struct AppContext: RequestContext {
    static let codec = JSONHummingbirdCodec()
    var coreContext: CoreRequestContextStorage
    init(source: ApplicationRequestContextSource) { coreContext = .init(source: source) }
    var requestDecoder: JSONHummingbirdCoder { .init(codec: Self.codec) }
    var responseEncoder: JSONHummingbirdCoder { .init(codec: Self.codec) }
}
```

The Swift type decides which values fit. An integer outside the target type's range,
a number that overflows `Double` or two keys that collapse into the same `String`
are decoding errors, not silent changes. `Double` and `Float` get the nearest binary value.

Dates use ISO-8601 by default, as in Hummingbird's own default coder. Set other
strategies through `JSONCodingOptions` in ``JSONHummingbirdCodec/init(parsing:writing:coding:)``.

## Exact values

`Request.parseExactJSON(context:using:)` returns a Swift-JSON `JSON` value that keeps
every digit and every key spelling. ``JSONHummingbirdResponse`` writes one back. These
work with any request context, including Hummingbird's `BasicRequestContext`.

## Schema validation

Compile a ``JSONHummingbirdSchema`` once at startup and call
``JSONHummingbirdSchema/requireValid(_:)`` per request. References are resolved
offline; nothing is fetched from the network.
