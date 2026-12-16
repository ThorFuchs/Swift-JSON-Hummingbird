# ADR 0001: Adapter design and HTTP status for rejected bodies

- Status: proposed on 2026-12-16

## Context

Swift-JSON-Vapor already offers Swift-JSON to Vapor applications (its ADRs 0001 to 0003). Hummingbird 2 users want the same: exact numbers, strict parsing, finite limits and offline schema validation, without giving up Hummingbird's own APIs. Swift-JSON is heading to 2.0 with API changes (typed throws, a new `Codable` facade), so the adapter must stay thin.

## Decision

1. One library product, `JSONHummingbird`, with the same building blocks and names as Swift-JSON-Vapor, with `Hummingbird` in place of `Vapor`: `JSONHummingbirdCodec`, `JSONHummingbirdCoder`, `JSONHummingbirdResponse`, `JSONHummingbirdSchema`, `JSONHummingbirdSchemaError`, `JSONHummingbirdRequestError` and `Request.parseExactJSON(context:using:)`.
2. Hummingbird chooses its coder through the request context's `requestDecoder` and `responseEncoder`. `JSONHummingbirdCoder` conforms to both protocols. `JSONHummingbirdRequestContext` is a ready-made basic context; applications with their own context return the coder from it.
3. Body collection uses the context's `maxUploadSize`, as Hummingbird's default `JSONDecoder` does. Hummingbird answers an oversize body with `413`.
4. Status codes match Swift-JSON-Vapor's ADR 0002: a `JSONFailure` while reading a body is wrapped in `JSONHummingbirdRequestError`, an `HTTPResponseError` with `413` for the parser's `inputBytes` limit, `500` for invalid limit configuration and `400` otherwise. `JSONHummingbirdSchemaError.invalid` answers `422`. `DecodingError` is left to Hummingbird, which answers `400`.
5. Error responses use Hummingbird's `HTTPError` body shape, `{"error":{"message":…}}`. Messages name only the failure code or limit, never request bytes or schema details.
6. No retroactive conformances on Swift-JSON or Hummingbird types (for example, `JSON` is not made a `ResponseGenerator`); wrapper types keep them out of every module that imports the adapter.
7. The package enables none of Hummingbird's optional traits.

## Consequences

- Code moves between the Vapor and Hummingbird adapters with mostly mechanical renames.
- The codec type is duplicated in both adapters (about 90 lines). If more adapters follow, the codec can move into Swift-JSON itself.
- Swift-JSON 2.0 will change the types that appear in this API (`JSON`, `JSONFailure`, options). Adopting it is a breaking change for this package (ADR 0002).
