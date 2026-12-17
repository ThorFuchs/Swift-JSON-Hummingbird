# Validating with JSON Schema

Check request bodies against a JSON Schema and answer mismatches with 422.

## Overview

``JSONHummingbirdSchema`` compiles a JSON Schema (Draft 2020-12) once and checks
exact values against it.

### Compile at startup

```swift
let source = try String(contentsOfFile: "Content/product.schema.json", encoding: .utf8)
let schema = try JSONHummingbirdSchema(source: source)
```

Compiling fails early for an invalid schema, an unsupported required vocabulary
or a `$ref` that cannot be resolved offline. Remote references are never fetched.

### Check each request

```swift
router.post("products") { request, context -> JSONHummingbirdResponse in
    let value = try await request.parseExactJSON(context: context)
    try schema.requireValid(value)
    return JSONHummingbirdResponse(value)
}
```

``JSONHummingbirdSchema/requireValid(_:)`` throws
``JSONHummingbirdSchemaError/invalid`` for a mismatch, which Hummingbird answers
with `422 Unprocessable Content`. The answer reveals neither the schema nor the value.

### Mismatch versus failure

A mismatch is a normal outcome. ``JSONHummingbirdSchema/validate(_:)`` returns it
as a result with `isValid == false`. A thrown error means validation itself could
not finish, for example because a limit was exceeded or the schema loops through
`$ref` endlessly. Those stay server-side errors, so a broken schema is never
mistaken for a bad request.

### Typed models after validation

Validate the exact value first, then decode it into a model if you need one:

```swift
let value = try await request.parseExactJSON(context: context)
try schema.requireValid(value)
let product = try JSONValueDecoder().decode(Product.self, from: value)
```
