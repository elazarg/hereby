#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
dir=experiments/preservation
lib=$(lake query Law:shared)
out=$(mktemp -d)
trap 'rm -r "$out"' EXIT
export LEAN_PATH="$out${LEAN_PATH:+:$LEAN_PATH}"
lean=(lake env lean -DautoImplicit=false -DwarningAsError=true -R "$dir" --load-dynlib="$lib")
for module in Criterion Size Preservation; do
  "${lean[@]}" -o "$out/$module.olean" "$dir/$module.lean"
done
if [[ $* == --check ]]; then
  "${lean[@]}" "$dir/Run.lean"
  "${lean[@]}" --run "$dir/Check.lean"
else
  "${lean[@]}" --run "$dir/Run.lean" "$@"
fi
