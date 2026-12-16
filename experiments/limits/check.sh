#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
lake build Law.AuditReport
lake env lean --run experiments/limits/Check.lean
python3 -B experiments/limits/history.py
