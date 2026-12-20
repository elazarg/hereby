#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
targets=(scale)
if [[ $# == 0 ]]; then
  targets+=(scaleTests)
fi
# Concurrent calls share a native build. Serialize the update only, so
# independent solver processes can still run at the same time.
flock . lake -q build "${targets[@]}" >&2
solver="$(lean --print-prefix)/bin/cadical"
exec ".lake/build/bin/${targets[-1]}" "$solver" "$@"
