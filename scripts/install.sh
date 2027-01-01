#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
bin="${BIN:-$HOME/.local/bin}"
mkdir -p "$bin"
xcrun swiftc -O Sources/*.swift -o "$bin/stay"
echo "installed $bin/stay"
