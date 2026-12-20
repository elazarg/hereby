#!/usr/bin/env bash
# Run after lake build law. Replay saved and live results with Node and Python.
set -euo pipefail
cd "$(dirname "$0")/.."
node checks/test-snapshot.cjs
node checks/test-domains.cjs
node checks/test-correspondence.cjs
node checks/edition.cjs
python3 -B checks/reader.py
node examples/decision/impact/test.cjs
node examples/calendar/records/check.cjs
