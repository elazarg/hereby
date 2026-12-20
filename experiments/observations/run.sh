#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
dir=experiments/observations
# Use the same modules as the symbolic runner. Lake places its build
# directory first on LEAN_PATH, ahead of any temporary compilation.
lib=$(flock . lake -q query +LawSearch.Reference Law:shared | tail -n 1)
lean=(lake env lean -DautoImplicit=false -DwarningAsError=true -R "$dir" --load-dynlib="$lib")
if [[ $# == 1 && $1 == --check ]]; then
  "${lean[@]}" "$dir/Run.lean"
  "${lean[@]}" --run "$dir/Check.lean"
else
  "${lean[@]}" --run "$dir/Run.lean" "$@"
fi
