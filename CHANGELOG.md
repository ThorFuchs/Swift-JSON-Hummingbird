# Changelog

All notable changes are listed here. The format follows [Keep a Changelog](https://keepachangelog.com), and versions follow [Semantic Versioning](https://semver.org).

## Unreleased

### Added

- `JSONHummingbirdCoder`: Hummingbird 2 `RequestDecoder` and `ResponseEncoder` on Swift-JSON.
- `JSONHummingbirdRequestContext`: a basic request context that uses it.
- `Request.parseExactJSON(context:using:)` and `JSONHummingbirdResponse` for exact JSON without `Codable`.
- `JSONHummingbirdSchema`: offline JSON Schema (Draft 2020-12) validation, `422` on a false verdict.
- `JSONHummingbirdRequestError`: `400`/`413` for bodies Swift-JSON rejects (ADR 0001).
- Example server, DocC catalog, Linux and macOS CI, allocation benchmarks.
