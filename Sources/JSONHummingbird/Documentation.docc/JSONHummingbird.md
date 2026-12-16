# ``JSONHummingbird``

Read and write JSON in Hummingbird 2 with Swift-JSON: exact numbers, strict parsing, finite limits and offline JSON Schema validation.

## Overview

`JSONHummingbird` connects [Swift-JSON](https://github.com/ThorFuchs/Swift-JSON) to
[Hummingbird 2](https://github.com/hummingbird-project/hummingbird). It replaces
Hummingbird's default Foundation JSON coder for the routes and contexts you choose,
and adds two things Foundation does not offer:

- **Exact values.** `9007199254740993` stays `9007199254740993`, `0.10` keeps its
  decimal value, and `"é"` and `"e\u{301}"` stay two different keys.
- **Strict, bounded input.** Duplicate keys, invalid UTF-8, `NaN` and trailing data
  are rejected, and every stage (parsing, model conversion, writing, schema
  validation) has its own finite limits.

Rejected bodies are answered with 400, 413 or 422, never with 500, and error
messages never contain request content.

```swift
import Hummingbird
import JSONHummingbird

struct Item: ResponseCodable {
    let id: Int
    let name: String
}

let router = Router(context: JSONHummingbirdRequestContext.self)
router.post("items") { request, context -> Item in
    try await request.decode(as: Item.self, context: context)
}
router.post("echo") { request, context -> JSONHummingbirdResponse in
    JSONHummingbirdResponse(try await request.parseExactJSON(context: context))
}
let app = Application(router: router)
try await app.runService()
```

The adapter is about exactness and validation, not speed: Hummingbird's default
coder is faster today. Use this one where exact numbers or schema validation matter.

## Topics

### Essentials

- <doc:GettingStarted>
- <doc:ChoosingARequestContext>
- <doc:WorkingWithExactJSON>
- <doc:ValidatingWithJSONSchema>
- <doc:ErrorsAndLimits>
- <doc:ComingFromSwiftJSONVapor>

### Typed models

- ``JSONHummingbirdCoder``
- ``JSONHummingbirdRequestContext``
- ``JSONHummingbirdCodec``

### Exact JSON

- ``HummingbirdCore/Request/parseExactJSON(context:using:)``
- ``JSONHummingbirdResponse``

### Schema validation

- ``JSONHummingbirdSchema``
- ``JSONHummingbirdSchemaError``

### Errors

- ``JSONHummingbirdRequestError``
