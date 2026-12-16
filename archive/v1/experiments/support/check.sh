#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
lake build Law.Support.Testimony
for example in Compare Norms Boundary; do
  lake env lean --run "experiments/support/$example.lean"
done
