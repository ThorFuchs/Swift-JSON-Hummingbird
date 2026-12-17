#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Builds the JSONHummingbird DocC site without the swift-docc-plugin dependency.
# Usage: Scripts/build-docs.sh [output-dir] [hosting-base-path]
# Warnings fail the build.
set -euo pipefail
cd "$(dirname "$0")/.."
out="${1:-.build/docs}"
base="${2:-}"
graphs=.build/docs-symbol-graphs
rm -rf "$graphs" "$out"
mkdir -p "$graphs" "$(dirname "$out")"
# dump-symbol-graph rebuilds the graphs every time; its output folder differs by platform.
written=$(swift package dump-symbol-graph --minimum-access-level public | sed -n 's/^Files written to //p')
cp "$written"/JSONHummingbird*.symbols.json "$graphs/"
args=(convert Sources/JSONHummingbird/Documentation.docc
    --additional-symbol-graph-dir "$graphs"
    --fallback-display-name JSONHummingbird
    --fallback-bundle-identifier com.github.thorfuchs.swift-json-hummingbird
    --warnings-as-errors
    --source-service github
    --source-service-base-url https://github.com/ThorFuchs/Swift-JSON-Hummingbird/blob/main
    --checkout-path "$PWD"
    --output-path "$out")
if [ -n "$base" ]; then
    args+=(--transform-for-static-hosting --hosting-base-path "$base")
fi
if command -v docc >/dev/null; then docc "${args[@]}"; else xcrun docc "${args[@]}"; fi
echo "Documentation written to $out"
