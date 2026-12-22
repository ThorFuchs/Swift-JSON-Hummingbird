# Changelog

All notable changes are listed here. The format follows [Keep a Changelog](https://keepachangelog.com), and versions follow [Semantic Versioning](https://semver.org).

## Unreleased

- Documentation website with a quick start, checked examples and guides, in the design of the Swift JSON site. It documents the latest release and moves to a new one by itself.
- The reference keeps its addresses. `Scripts/build_site.py` replaces `Scripts/build-docs.sh`.

## 1.0.0 - 2026-12-21

First stable release of the Hummingbird 2 line, on the final Swift-JSON 2.0.0. Same API as 1.0.0-beta.3.

### Changed

- Depends on Swift-JSON `from: "2.0.0"` (was `from: "2.0.0-beta.1"`).
- README performance numbers measured with Swift-JSON 2.0.0: the default coder is now 1.6 to 2.3 times faster (was 5 to 19 times with Swift-JSON 1.13.0).

## 1.0.0-beta.3 - 2026-12-20

Runs on Swift-JSON 2.0.0-beta.1. Swift 6.2 is now enough.

### Changed

- Depends on Swift-JSON `from: "2.0.0-beta.1"` (was 1.13.0). The adapter's own API is unchanged; Swift-JSON types it exposes follow the [Swift-JSON 2.0 migration guide](https://github.com/ThorFuchs/Swift-JSON/blob/main/Documentation/Migration/2.0.md).
- Cancellation arrives as `JSONFailure.cancelled` (Swift-JSON 2.0) instead of `CancellationError`. Request entry points pass it through instead of wrapping it in `JSONHummingbirdRequestError`, so a cancelled task never answers 400.
- Numbers are written in plain decimal notation (`19.99`, `100`), as Swift-JSON 2.0 does.
- `swift-tools-version: 6.2`; CI adds a Swift 6.2.3 job.

## 1.0.0-beta.2 - 2026-12-18

No API or behavior changes since 1.0.0-beta.1.

### Documentation

- Every public symbol documented in plain language, with examples.
- DocC catalog with six guides: getting started, choosing a request context, exact JSON, JSON Schema, errors and limits, and coming from Swift-JSON-Vapor.
- `Scripts/build-docs.sh` builds the DocC site with warnings as errors; the Documentation workflow checks it on pull requests and publishes it to GitHub Pages from `main`.
- Tests that compile and check the documentation's examples.
- README rewritten: badges, a comparison with Hummingbird's default coder, features, related projects and links to the documentation.

### Tests

- Tests for every error kind (status, message, identifier), unencodable models, writing limits, cancellation, `Content-Length` and concurrent requests. Line coverage of the library: 99%.

### Project

- Code of conduct, support policy, release guide, issue forms, pull request template, `CODEOWNERS`, `.editorconfig` and `.gitattributes`.

## 1.0.0-beta.1 - 2026-12-16

### Added

- `JSONHummingbirdCoder`: Hummingbird 2 `RequestDecoder` and `ResponseEncoder` on Swift-JSON.
- `JSONHummingbirdRequestContext`: a basic request context that uses it.
- `Request.parseExactJSON(context:using:)` and `JSONHummingbirdResponse` for exact JSON without `Codable`.
- `JSONHummingbirdSchema`: offline JSON Schema (Draft 2020-12) validation, `422` on a false verdict.
- `JSONHummingbirdRequestError`: `400`/`413` for bodies Swift-JSON rejects (ADR 0001).
- Example server, DocC catalog, Linux and macOS CI, allocation benchmarks.
