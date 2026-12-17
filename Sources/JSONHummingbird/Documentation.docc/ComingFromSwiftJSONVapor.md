# Coming from Swift-JSON-Vapor

Map the Vapor adapter's names and habits to this package.

## Overview

[Swift-JSON-Vapor](https://github.com/ThorFuchs/Swift-JSON-Vapor) and this package
share their design and their status codes. Code moves between them with mostly
mechanical renames.

### Names

| Swift-JSON-Vapor | JSONHummingbird |
|---|---|
| `JSONVaporCodec` | ``JSONHummingbirdCodec`` |
| `JSONVaporContentCoder` | ``JSONHummingbirdCoder`` |
| `ContentConfiguration.useJSONVapor()` | ``JSONHummingbirdRequestContext`` or your own context |
| `req.parseExactJSON(using:)` | ``HummingbirdCore/Request/parseExactJSON(context:using:)`` |
| `JSONVaporResponse` | ``JSONHummingbirdResponse`` |
| `JSONVaporSchema` | ``JSONHummingbirdSchema`` |
| `JSONVaporSchemaError` | ``JSONHummingbirdSchemaError`` |
| `JSONVaporRequestError` (`AbortError`) | ``JSONHummingbirdRequestError`` (`HTTPResponseError`) |

### Differences

- **Where the coder is chosen.** Vapor registers it globally per media type;
  Hummingbird takes it from the request context.
- **Body size.** `parseExactJSON` takes the context, because Hummingbird's upload
  limit (`maxUploadSize`) lives there.
- **Per-call `userInfo`.** Hummingbird's coder protocols have no `userInfo`
  parameter; set defaults in `JSONCodingOptions` instead.
- **Error bodies.** Errors use Hummingbird's `{"error":{"message":…}}` shape.
