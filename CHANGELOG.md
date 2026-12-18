# Changelog

All notable changes are listed here. The format follows [Keep a Changelog](https://keepachangelog.com), and versions follow [Semantic Versioning](https://semver.org).

## Unreleased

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
