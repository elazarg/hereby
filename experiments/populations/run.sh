#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
lib=$(flock . lake -q query Law:shared | tail -n 1)
exec lake env lean -DautoImplicit=false -DwarningAsError=true --load-dynlib="$lib" \
  --run experiments/populations/Run.lean "$@"
