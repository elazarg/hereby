#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
lib=$(lake query Law:shared)
dir=experiments/interaction
out=$(mktemp -d)
trap 'rm -r "$out"' EXIT
export LEAN_PATH="$out${LEAN_PATH:+:$LEAN_PATH}"
lean=(lake env lean -DautoImplicit=false -DwarningAsError=true -R "$dir" --load-dynlib="$lib")
for name in Interaction Policy KnowMoves StateReport Protocol; do
  "${lean[@]}" -o "$out/$name.olean" "$dir/$name.lean"
done
for name in Inquiry Registry Receipt Hearing; do
  "${lean[@]}" --run "$dir/$name.lean"
done
"${lean[@]}" --run "$dir/Trace.lean" > "$out/trace.json"
if [[ $# == 1 && $1 == --gdl ]]; then
  python3 -B "$dir/gdl.py" "$out/trace.json"
  shift
fi
"${lean[@]}" --run "$dir/Amendment.lean" "$@"
