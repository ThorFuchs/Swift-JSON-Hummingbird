# Choosing a request context

Decide where Swift-JSON's coder comes from and which limits it uses.

## Overview

Hummingbird takes its JSON coder from the request context: `requestDecoder` for
`request.decode(as:context:)` and `responseEncoder` for `ResponseEncodable`
results. You have three options.

### Use the ready-made context

``JSONHummingbirdRequestContext`` is Hummingbird's `BasicRequestContext` with
``JSONHummingbirdCoder`` and default limits. It is the quickest start:

```swift
let router = Router(context: JSONHummingbirdRequestContext.self)
```

### Return the coder from your own context

Most applications already have a context, for example to carry an authenticated
user. Add the two properties, and keep the codec in one static place so every
request shares it:

```swift
struct AppContext: RequestContext {
    static let codec: JSONHummingbirdCodec = {
        var limits = JSONLimits.balanced
        limits[.inputBytes] = 256 * 1024
        return JSONHummingbirdCodec(parsing: .init(limits: limits))
    }()

    var coreContext: CoreRequestContextStorage
    var user: User?

    init(source: ApplicationRequestContextSource) {
        coreContext = .init(source: source)
    }

    var requestDecoder: JSONHummingbirdCoder { .init(codec: Self.codec) }
    var responseEncoder: JSONHummingbirdCoder { .init(codec: Self.codec) }
}
```

### Keep Hummingbird's coder and use only the exact path

``HummingbirdCore/Request/parseExactJSON(context:using:)``, ``JSONHummingbirdResponse`` and
``JSONHummingbirdSchema`` work with any context, including `BasicRequestContext`.
Routes that need exact values or validation use them; everything else keeps
Hummingbird's default Foundation coder.

### Dates and other strategies

The default codec reads and writes dates as ISO-8601 text, like Hummingbird's
default coder. Choose other `Date` and `Data` strategies through
`JSONCodingOptions`:

```swift
let codec = JSONHummingbirdCodec(coding: .init(dateStrategy: .secondsSince1970))
```
