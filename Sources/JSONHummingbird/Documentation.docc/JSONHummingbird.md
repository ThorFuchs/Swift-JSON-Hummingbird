# ``JSONHummingbird``

Swift-JSON as Hummingbird 2's `application/json` coder, with exact JSON routes and offline JSON Schema validation.

## Overview

`JSONHummingbird` lets a Hummingbird application decode and encode JSON with
[Swift-JSON](https://github.com/ThorFuchs/Swift-JSON). It keeps decimal numbers exact,
preserves Unicode key identity, rejects duplicate keys and enforces finite limits.

Opt in through the request context:

```swift
let router = Router(context: JSONHummingbirdRequestContext.self)
router.post("products") { request, context -> Product in
    try await request.decode(as: Product.self, context: context)
}
```

Routes that must not lose precision skip `Codable`:

```swift
router.post("echo") { request, context -> JSONHummingbirdResponse in
    JSONHummingbirdResponse(try await request.parseExactJSON(context: context))
}
```

## Topics

### Essentials

- <doc:TypedAndExactJSON>
- <doc:ErrorsAndLimits>

### Coding

- ``JSONHummingbirdCodec``
- ``JSONHummingbirdCoder``
- ``JSONHummingbirdRequestContext``

### Exact JSON

- ``JSONHummingbirdResponse``

### Schema validation

- ``JSONHummingbirdSchema``
- ``JSONHummingbirdSchemaError``

### Errors

- ``JSONHummingbirdRequestError``
