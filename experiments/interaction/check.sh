#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
lib=$(lake query Law:shared)
dir=experiments/interaction
out=$(mktemp -d)
trap 'rm -r "$out"' EXIT
export LEAN_PATH="$out${LEAN_PATH:+:$LEAN_PATH}"
for name in Interaction Policy; do
  lake env lean -R "$dir" -o "$out/$name.olean" "$dir/$name.lean"
done
for name in Inquiry Registry; do
  lake env lean --load-dynlib="$lib" --run "$dir/$name.lean"
done
lake env lean --load-dynlib="$lib" --run "$dir/Amendment.lean" "$@"
