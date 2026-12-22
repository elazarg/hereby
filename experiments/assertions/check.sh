#!/usr/bin/env bash
# Run after `lake build law`. The two checks are independent.
set -u
cd "$(dirname "$0")"
python3 -B check.py & compare=$!
python3 -B test_say.py; words=$?
wait $compare && exit $words
