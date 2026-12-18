# Contributing

Thank you for helping. Bug reports, documentation fixes and focused improvements to the exact JSON, typed `Codable` or schema paths are welcome. Everyone taking part follows the [code of conduct](CODE_OF_CONDUCT.md); for questions, see [SUPPORT.md](SUPPORT.md).

## Report a problem

Open a [GitHub issue](https://github.com/ThorFuchs/Swift-JSON-Hummingbird/issues/new/choose); the bug report form asks for:
- the package versions from `Package.resolved` (Swift-JSON, Hummingbird);
- your OS, architecture and `swift --version`;
- a minimal JSON body or model that reproduces the problem, and what you expected.

Keep exact number spellings and Unicode key spellings when they matter. Never include credentials or real customer data. Report security issues privately; see [SECURITY.md](SECURITY.md).

## Make a change

1. Branch from `main` and open a pull request; the template lists the checks below.
2. Add or update a Swift Testing test for any behavior change. Keep examples in README.md and the DocC catalog in sync with `DocumentationExampleTests`.
3. Run `swift build`, `swift test` and `Scripts/build-docs.sh` (DocC, warnings are errors). CI runs the tests on Linux and builds the package and its tests on macOS.
4. Document public API changes in doc comments, and update the DocC articles and README when behavior changes.
5. Update `CHANGELOG.md` under "Unreleased".

## Releases

The major version tracks the Hummingbird major (ADR 0002): `1.x` is Hummingbird 2, released as `1.0.0-beta.N` until the adapter is on Swift-JSON 2.0. The maintainer tags releases from `main` as plain SemVer tags without a `v` prefix; the steps are in [RELEASING.md](RELEASING.md).

Changes to public API, dependencies or supported platforms need a short ADR in `Documentation/Decisions/`.
