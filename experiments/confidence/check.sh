#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
lib=$(lake query Law:shared)
dir=experiments/confidence
mkdir -p "$dir/.lake"
out=$(mktemp -d "$dir/.lake/check.XXXXXXXX")
trap 'rm -r "$out"' EXIT
mkdir "$out/Weights"
export LEAN_PATH="$out${LEAN_PATH:+:$LEAN_PATH}"
for name in Certificate Conditions Merge Search Records Judgments Meaning Decide Elicit Menu Scouts Marginals Updating; do
  lake env lean -R "$dir" -o "$out/Weights/$name.olean" "$dir/Weights/$name.lean"
done
lake env lean --load-dynlib="$lib" --run "$dir/Check.lean"
