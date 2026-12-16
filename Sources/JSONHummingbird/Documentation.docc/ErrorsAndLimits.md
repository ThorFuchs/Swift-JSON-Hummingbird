# Errors and limits

How rejected bodies reach the client, and which limits apply.

## Status codes

| Problem | Status |
|---|---|
| Malformed JSON, duplicate keys, invalid UTF-8, a parser limit | 400 (``JSONHummingbirdRequestError``) |
| Body larger than the context's `maxUploadSize` | 413 (Hummingbird) |
| Body larger than the parser's `inputBytes` limit | 413 (``JSONHummingbirdRequestError``) |
| Body does not fit the requested model | 400 (Hummingbird maps `DecodingError`) |
| Body fails the JSON Schema | 422 (``JSONHummingbirdSchemaError/invalid``) |
| Invalid limit configuration, schema evaluation failure, response writing failure | 500 |

Error bodies use Hummingbird's `HTTPError` shape, `{"error":{"message":"…"}}`, and
never contain request bytes or schema details. ``JSONHummingbirdRequestError/failure``
keeps the original Swift-JSON failure for your own policy.

## Limits

Hummingbird collects the body up to the context's `maxUploadSize`. Swift-JSON then
applies its own finite limits to parsing, model conversion, writing and schema
evaluation, each with a separate budget. They are logical limits, not CPU-time
or memory guarantees. The adapter never logs request bodies.
