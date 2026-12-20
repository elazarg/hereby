#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
dir=experiments/observations
lib=$(lake query Law:shared)
out=$(mktemp -d)
trap 'rm -r "$out"' EXIT
export LEAN_PATH="$out${LEAN_PATH:+:$LEAN_PATH}"
lean=(lake env lean -DautoImplicit=false -DwarningAsError=true -R "$dir" --load-dynlib="$lib")
for module in Observations Reference; do
  "${lean[@]}" -o "$out/$module.olean" "$dir/$module.lean"
done
if [[ $# == 1 && $1 == --check ]]; then
  "${lean[@]}" "$dir/Run.lean"
  "${lean[@]}" --run "$dir/Check.lean"
else
  "${lean[@]}" --run "$dir/Run.lean" "$@"
fi
