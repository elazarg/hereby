#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
lib=$(lake query Law:shared)
lake env lean --load-dynlib="$lib" --run experiments/scale/Search.lean "$(lean --print-prefix)/bin/cadical" "$@"
