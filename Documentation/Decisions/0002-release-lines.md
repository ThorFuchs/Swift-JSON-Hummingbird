# ADR 0002: Release lines

- Status: proposed on 2026-12-16, needs the maintainer's decision

## Context

Hummingbird's current major is 2 (2.29.0 in December 2026); there is no Hummingbird 3 beta. Swift-JSON-Vapor ties its major to the Vapor major and keeps one branch per Vapor major (its ADR 0003). This adapter's public API also exposes Swift-JSON types, and Swift-JSON 2.0 will change them. Moving from Swift-JSON 1.x to 2.x is therefore a breaking change for this package as well.

## Decision (proposed)

1. One repository. `main` targets Hummingbird 2.
2. The adapter's major tracks the Hummingbird major, as in Swift-JSON-Vapor: `1.x` is Hummingbird 2.
3. Until the package has adopted Swift-JSON 2.0, `main` releases `1.0.0-beta.N` against Swift-JSON 1.x. `1.0.0` is the first release on Swift-JSON 2.0. This keeps the Swift-JSON 2.0 move from costing a major version.
4. When Hummingbird 3 appears, `main` moves to it as `2.x` and a `hummingbird2` branch keeps `1.x`, with fixes on `main` first, as in Swift-JSON-Vapor.
5. Platform floors follow the stricter of Swift-JSON and Hummingbird: Linux and macOS 15 today.

## Consequences

- Applications depend on `from: "1.0.0-beta.1"` until `1.0.0`; a new beta may break the API.
- Version numbers do not line up with Swift-JSON-Vapor (`2.x` for Vapor 5), because each adapter follows its own framework's major.
