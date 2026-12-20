# Getting started

Add the package, pick a request context and write your first routes.

## Overview

### Add the dependency

In `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/hummingbird-project/hummingbird.git", from: "2.29.0"),
    .package(url: "https://github.com/ThorFuchs/Swift-JSON-Hummingbird.git", from: "1.0.0-beta.3"),
],
targets: [
    .executableTarget(name: "App", dependencies: [
        .product(name: "Hummingbird", package: "hummingbird"),
        .product(name: "JSONHummingbird", package: "Swift-JSON-Hummingbird"),
    ]),
]
```

Add `.product(name: "JSON", package: "Swift-JSON")` too if your code works with
`JSON` values directly. The package needs Swift 6.2 or later and runs on Linux and macOS 15
or later.

### Use Swift-JSON for Codable models

Create the router with ``JSONHummingbirdRequestContext``. Handlers decode and
return `Codable` models exactly as with Hummingbird's default coder:

```swift
struct Product: ResponseCodable {
    let name: String
    let price: Double
}

let router = Router(context: JSONHummingbirdRequestContext.self)
router.post("products") { request, context -> Product in
    try await request.decode(as: Product.self, context: context)
}
```

Already have a context of your own? See <doc:ChoosingARequestContext>.

### Keep numbers exact

When a `Double` is not good enough, skip `Codable`:

```swift
import JSON

router.post("echo") { request, context -> JSONHummingbirdResponse in
    let value: JSON = try await request.parseExactJSON(context: context)
    return JSONHummingbirdResponse(value)
}
```

See <doc:WorkingWithExactJSON>.

### Run it

```swift
let app = Application(router: router, configuration: .init(address: .hostname("127.0.0.1", port: 8080)))
try await app.runService()
```

```sh
curl -X POST -H 'content-type: application/json' \
     --data '{"id":9007199254740993}' localhost:8080/echo
# {"id":9007199254740993}
```

The repository's `Examples/HummingbirdServer` is a complete server with typed,
exact and schema-validated routes.
