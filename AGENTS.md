# Working in Swift-JSON-Hummingbird

`JSONHummingbird` is a small opt-in adapter: Swift-JSON as Hummingbird 2's `application/json` request decoder and response encoder, exact JSON request/response helpers and offline JSON Schema validation. It is the Hummingbird sibling of [Swift-JSON-Vapor](https://github.com/ThorFuchs/Swift-JSON-Vapor); keep both adapters' names and behavior aligned.

## Build and test

```sh
swift build
swift test
```

A change is done when its tests exist, `swift test` passes, `Scripts/build_site.py` builds and checks the website and CI is green on Linux and macOS. Do not create evidence folders, dossiers, receipts or manifests; CI and tests are the evidence.

## Rules

- **Package boundary:** one library product, `JSONHummingbird`; direct dependencies are Swift-JSON and Hummingbird only. A new dependency needs an ADR.
- **Versions:** depend on version ranges (`from:`), not exact pins, so consumers can resolve together with their other packages.
- **Platforms:** Linux first, macOS 15 (Swift-JSON's floor). No iOS, tvOS, watchOS or visionOS.
- **Hummingbird traits:** the adapter enables none of Hummingbird's optional traits (`traits: []`); applications choose their own.
- **HTTP errors:** request-side rejections are `HTTPResponseError`s with 4xx status (ADR 0001); messages never contain request bytes.
- **Exactness:** the exact path never goes through `Double`, `Any` or Foundation JSON. Typed `Codable` conversion must fail instead of silently narrowing.
- **Thin surface:** wrap Swift-JSON, don't extend it. No retroactive conformances on Swift-JSON or Hummingbird types.
- **Concurrency:** Swift 6 language mode, strict concurrency, no `@unchecked Sendable`.
- **Documentation:** every public symbol has a doc comment (summary, parameters, returns, throws). Examples in README.md and the DocC catalog are compiled by `DocumentationExampleTests`; keep them in sync. The website and its checked requests are described in [Documentation/Site](Documentation/Site/README.md); its shared files are the same in Swift-JSON-Macros and Swift-JSON-Vapor.
- **Decisions:** short ADRs in `Documentation/Decisions/`, only for public API, dependency or platform changes.
- **Versioning:** SemVer tags without `v` prefix; the major tracks the Hummingbird major (ADR 0002): `1.x` = Hummingbird 2, `1.0.0` is the first release on Swift-JSON 2.0.
- **Releases:** follow [RELEASING.md](RELEASING.md); release notes live in `Documentation/ReleaseNotes/`.
- **Owner approval:** don't push to `main`, tag, publish or open upstream issues/PRs at Hummingbird without the owner's approval.
- **Gotcha:** the clone directory name is the package identity (case-insensitive). Keep it `Swift-JSON-Hummingbird`, or the example's `.package(path: "../..")` reference breaks.
