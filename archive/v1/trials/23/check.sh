#!/usr/bin/env bash
# Full frozen replay. Keep this separate from the evolving live suite.
set -euo pipefail
cd "$(dirname "$0")/../.."
dir=trials/23
out="${1:-$(mktemp -d)}"
mkdir -p "$out"
if [[ -f history/replay.py ]]; then
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  python3 -B history/replay.py 23 --restore "$tmp/edition"
  bash "$tmp/edition/$dir/check.sh" "$(realpath "$out")"
  exit
fi
sha256sum --check --quiet "$dir/language.sha256"
sha256sum --check --quiet "$dir/corpus.sha256"
python3 -B "$dir/check.py" --output "$out/data.json"
python3 -B "$dir/review.py" --output "$out/challenges.json"
python3 -B "$dir/grids.py"
python3 -B "$dir/limits.py"
python3 -B "$dir/explore.py" "$out"
printf 'Trial 23 passed. Open %s/law-trial-23.html\n' "$out"
