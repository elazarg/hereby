#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
source checks/common.sh
setup Law.Hebrew Law.Strategy Law.Quantification Law.Focus
study=experiments/conditional
for part in Kernel Choice; do
  "$leanbin" -R "$study" -o "$tmpdir/$part.olean" "$study/$part.lean"
done
"$leanbin" -R "$study" --run "$study/Check.lean"
