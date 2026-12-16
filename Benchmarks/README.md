# Benchmarks

Compares Hummingbird's default JSON coder (Foundation `JSONEncoder`/`JSONDecoder` with
ISO-8601 dates, as `RequestContext` provides them) with `JSONHummingbirdCoder`. Both are
called through Hummingbird's `ResponseEncoder`/`RequestDecoder` protocols, for a single
item and an array of 100. It uses Hummingbird's own harness,
[ordo-one/benchmark](https://github.com/ordo-one/benchmark).

This is a standalone package, so the `JSONHummingbird` library gains no dependency.
Each coder must round-trip the fixture before anything is measured.

```sh
# Malloc counts:
swift package --package-path Benchmarks --allow-writing-to-package-directory benchmark baseline update counts
# Wall clock:
BENCHMARK_MODE=time swift package --package-path Benchmarks --allow-writing-to-package-directory benchmark baseline update time
swift package --package-path Benchmarks benchmark baseline read time --format markdown
```

`BENCHMARK_MODE=smoke` runs every benchmark once.

CI (`.github/workflows/benchmarks.yml`, Linux only) compares malloc counts of a pull
request with its base and fails on a regression above 2% at p90. Wall-clock runs
on `main` are informative only.
