#!/bin/sh
# Build and open the parallel Orca desktop shell. macOS with Swift 6 and Xcode.
set -eu
ROOT="$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)"
cd "$ROOT/host"
swift build -c release
exec "$ROOT/host/.build/release/orca-loom" \
  --document "$ROOT/Documents/shell.loom" \
  --fixture "$ROOT/fixtures/desktop-snapshot.json" \
  "$@"
