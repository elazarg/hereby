#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
lib=$(lake query Law:shared)
lake env lean --load-dynlib="$lib" --run experiments/bitsets/Compare.lean "$@"
if (( $# == 0 )); then
  tmp=$(mktemp -d)
  trap 'rm -r "$tmp"' EXIT
  for unit in days EUR; do
    printf 'type Q = 1\nunit Q = %s\ndefine q(x:Q)\nunder Self if x = x\n' "$unit" > "$tmp/$unit.law"
  done
  if lake env lean --load-dynlib="$lib" --run experiments/bitsets/Compare.lean \
      "$tmp/days.law" "$tmp/EUR.law" 'q(1)' > "$tmp/result" 2>&1; then
    echo 'accepted incompatible units' >&2
    exit 1
  fi
  grep -F 'incompatible output signatures for q' "$tmp/result" >/dev/null || { cat "$tmp/result" >&2; exit 1; }
fi
