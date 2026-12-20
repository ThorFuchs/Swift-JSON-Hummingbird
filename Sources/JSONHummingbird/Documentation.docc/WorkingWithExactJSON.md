# Working with exact JSON

Read and write JSON values without losing digits or key spellings.

## Overview

`Codable` converts every number to a Swift type. A `Double` cannot hold
`9007199254740993` or `0.1` exactly, and a Swift `String` key treats `"é"` and
`"e\u{301}"` as the same key. For money, identifiers, signatures or data you
forward unchanged, work with Swift-JSON's `JSON` value instead.

### Read a request body

```swift
router.post("orders") { request, context -> JSONHummingbirdResponse in
    let order = try await request.parseExactJSON(context: context)
    guard let total = order.objectValue?["total"]?.numberValue else {
        throw HTTPError(.badRequest, message: "Missing total.")
    }
    // `total` is exactly 19.99, not the nearest Double.
    return JSONHummingbirdResponse(order)
}
```

``HummingbirdCore/Request/parseExactJSON(context:using:)`` collects the body up to the context's
`maxUploadSize`, then parses it under the codec's limits. Invalid JSON, duplicate
keys and exceeded limits throw ``JSONHummingbirdRequestError``, which Hummingbird
answers with 400 or 413.

### Send a value

``JSONHummingbirdResponse`` writes a `JSON` value as a `200 OK` response with
`Content-Type: application/json; charset=utf-8`. The whole body is written before
the response is created, so a writing error never sends half a document.

### Spelling is normalized

Values are exact, but their spelling may change on the way out: whitespace is
not kept, and the normalized spelling drops trailing zeros (`19.990` is written
`19.99`, `1E2` as `100`). Both spellings mean the same number. When you need the text as the client sent
it, ask the number for it: `numericText(style: .preserved)`.

### Combine with models

You can parse once and decide per field: keep the exact value where it matters,
and decode the rest with Swift-JSON's `JSONValueDecoder` or ``JSONHummingbirdCodec``.
