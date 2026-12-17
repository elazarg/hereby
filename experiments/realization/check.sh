#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
lake build
# Recheck the embedded book even when only the .law source changed.
lake env lean -DautoImplicit=false -DwarningAsError=true -R "$PWD" "$PWD/Registry.lean"
echo "Verified the model and policy theorems, the registry table, and the minima of 8 and 6."
