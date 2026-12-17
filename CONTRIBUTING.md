# Contributing

Thank you for helping. Bug reports, documentation fixes and focused improvements to the exact JSON, typed `Codable` or schema paths are welcome.

## Report a problem

Open a GitHub issue with:
- the package versions from `Package.resolved` (Swift-JSON, Hummingbird);
- your OS, architecture and `swift --version`;
- a minimal JSON body or model that reproduces the problem, and what you expected.

Keep exact number spellings and Unicode key spellings when they matter. Never include credentials or real customer data. Report security issues privately; see [SECURITY.md](SECURITY.md).

## Make a change

1. Branch from `main` and open a pull request.
2. Add or update a Swift Testing test for any behavior change.
3. Run `swift build`, `swift test` and `Scripts/build-docs.sh` (DocC, warnings are errors). CI runs the tests on Linux and builds the package and its tests on macOS.
4. Update `CHANGELOG.md` under "Unreleased".

## Releases

The major version tracks the Hummingbird major (ADR 0002): `1.x` is Hummingbird 2, released as `1.0.0-beta.N` until the adapter is on Swift-JSON 2.0. The maintainer tags releases from `main` as plain SemVer tags without a `v` prefix. Before a tag: CI is green on `main`, the "Unreleased" changelog section gets the version and date, and the README's status line is updated.

Changes to public API, dependencies or supported platforms need a short ADR in `Documentation/Decisions/`.
