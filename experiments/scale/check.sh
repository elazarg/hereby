#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
lib=$(lake query Law:shared)
out=$(mktemp -d)
trap 'rm -r "$out"' EXIT
export LEAN_PATH="$out${LEAN_PATH:+:$LEAN_PATH}"
lean=(lake env lean -DwarningAsError=true --load-dynlib="$lib")
compile() {
  local dir=$1 module=$2
  "${lean[@]}" -R "$dir" -o "$out/$module.olean" "$dir/$module.lean"
}
scale=experiments/scale
for m in Observations Reference; do compile experiments/observations "$m"; done
for m in Gates Solver Search Diagram Portable; do compile "$scale" "$m"; done
solver="$(lean --print-prefix)/bin/cadical"
if [[ $# == 0 ]]; then
  for m in ScopeLaw SolverTest DiagramTest; do compile "$scale" "$m"; done
  "${lean[@]}" "$scale/Run.lean"
  "${lean[@]}" --run "$scale/Check.lean" "$solver"
else
  "${lean[@]}" --run "$scale/Run.lean" "$solver" "$@"
fi
