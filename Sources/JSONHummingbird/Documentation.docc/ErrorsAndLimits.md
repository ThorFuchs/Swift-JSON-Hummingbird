# Errors and limits

Which status each rejected body gets, and which limits protect the server.

## Overview

### Status codes

| Problem | Status | Thrown as |
|---|---|---|
| Malformed JSON, duplicate keys, invalid UTF-8, a parser limit | 400 | ``JSONHummingbirdRequestError`` |
| Body larger than the context's `maxUploadSize` | 413 | Hummingbird's own error |
| Body larger than the parser's `inputBytes` limit | 413 | ``JSONHummingbirdRequestError`` |
| Body does not fit the requested model | 400 | `DecodingError`, mapped by Hummingbird |
| Body does not match the JSON Schema | 422 | ``JSONHummingbirdSchemaError/invalid`` |
| Invalid limit configuration, schema evaluation failure, response writing failure | 500 | Swift-JSON's own errors |

### Response bodies

Client errors use Hummingbird's `HTTPError` shape:

```json
{"error":{"message":"Invalid JSON request body (duplicateKey)."}}
```

Messages name the failure code or the limit, never request content or schema
details. For logs and metrics, ``JSONHummingbirdRequestError/identifier`` gives a
stable `json.<category>.<code>` string, and ``JSONHummingbirdRequestError/failure``
keeps Swift-JSON's full failure.

### Your own policy

Catch ``JSONHummingbirdRequestError`` in a handler or middleware to answer
differently, for example to rate-limit clients that keep hitting limits.

### Limits

Two layers protect the server:

1. Hummingbird collects at most the context's `maxUploadSize` (2 MiB by default).
2. Swift-JSON then applies its own limits, with a separate budget for each stage:
   parsing (`JSONParsingOptions`), model conversion (`JSONCodingOptions`),
   writing (`JSONWritingOptions`) and schema validation (`JSONSchemaOptions`).

All are finite by default. They are logical limits on input size, nesting,
number length and work, not CPU-time or memory guarantees. Every stage also checks
for task cancellation.

The adapter never logs request bodies. Authentication, logging and rate limiting
remain your application's job.
