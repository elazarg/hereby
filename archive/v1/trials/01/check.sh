#!/usr/bin/env bash
# From any working directory, run the current comparison and the separate revision.
set -euo pipefail
cd "$(dirname "$0")/../.."
lake build law tests
.lake/build/bin/tests
.lake/build/bin/law print | diff -u trials/01/development.law -
.lake/build/bin/law read trials/01/development.law >/dev/null
tmpdir="$(mktemp -d)"
trap 'rm -f "$tmpdir"/*; rmdir "$tmpdir"' EXIT
cp trials/01/{First,Second}.lean experiments/Schemas.lean "$tmpdir"
export LEAN_PATH="$tmpdir:$(lake env printenv LEAN_PATH)"
leanbin="$(lake env which lean)"
root="$PWD"
cd "$tmpdir"
"$leanbin" -o First.olean --run First.lean | tee first.txt
diff -u "$root/trials/01/first.txt" first.txt
"$leanbin" -o Schemas.olean Schemas.lean
"$leanbin" Second.lean
