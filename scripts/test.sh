#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
build="$(mktemp -d)"
trap 'rm -rf "$build"' EXIT
xcrun swiftc Sources/Rules.swift Sources/Length.swift Tests/main.swift -o "$build/run"
"$build/run"
