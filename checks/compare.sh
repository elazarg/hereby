#!/usr/bin/env bash
# The packages share namespace names. Only the exchange types cross builds.
set -euo pipefail
cd "$(dirname "$0")/.."
lake build compare
mkdir -p .lake/bridge
lake env lean -R checks -o .lake/bridge/Exchange.olean checks/Exchange.lean
(
  cd archive/v1
  lake build Law.Hebrew Law.Strategy Law.Query >&2
  mapfile -t inputs < <(find examples experiments trials -name '*.book' | LC_ALL=C sort)
  [[ ${#inputs[@]} -eq 122 ]]
  LEAN_PATH="../../.lake/bridge" lake env lean --run ../../checks/Export.lean "${inputs[@]}"
) | .lake/build/bin/compare
