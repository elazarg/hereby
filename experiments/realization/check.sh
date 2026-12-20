#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
lake build
# Recheck the embedded books even when only a .law source changed.
for proof in Registry Slips; do
  lake env lean -DautoImplicit=false -DwarningAsError=true -R "$PWD" "$PWD/$proof.lean"
done
echo "Verified registry identification (8 and 6), conflict bounds (3 and 2), voting thresholds and the six slip cases."
