#!/usr/bin/env bash
# Characterize the reviewed edition separately from the release checks.
set -euo pipefail
cd "$(dirname "$0")/../.."
lake build Law.AuditReport
lake env lean --run experiments/composition/Register.lean
lake env lean --run experiments/composition/Boundaries.lean
python3 -B experiments/composition/survey.py
./lawbook run experiments/composition/awareness.book | diff -u experiments/composition/awareness.txt -
