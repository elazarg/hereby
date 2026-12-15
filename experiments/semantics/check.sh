#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
dir=experiments/semantics
out="${1:-/tmp/law-semantics}"
mkdir -p "$out"
lake build Law.Continuations Law.Hebrew
lake env lean "$dir/Distinguish.lean"
lake env lean "$dir/Rights.lean"
lake env lean --run "$dir/Amendment.lean" --table > "$out/partitions.tsv"
grep -v '^CELL' "$out/partitions.tsv"
python3 -B "$dir/explorer.py" < "$out/partitions.tsv" > "$out/meaning.html"
python3 -B "$dir/compare.py" > "$out/results.txt"
diff -u "$dir/results.txt" "$out/results.txt"
cat "$out/results.txt"
