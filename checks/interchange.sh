#!/usr/bin/env bash
# Run after lake build law. Replay saved and live results with Node, Python and Git.
set -euo pipefail
cd "$(dirname "$0")/.."
node checks/test-snapshot.cjs
node checks/test-domains.cjs
node checks/test-correspondence.cjs
node checks/edition.cjs
python3 -B checks/reader.py
python3 -B lawbooks/check.py
node lawbooks/check-distinctions.mjs
node lawbooks/check-keys.mjs
node lawbooks/check-scope.mjs
node checks/test-witness-scope.mjs
node checks/test-reading.mjs
node checks/test-provisions.mjs
node checks/test-subjects.mjs
node checks/test-introductions.mjs
node checks/test-references.mjs
node examples/decision/impact/test.cjs
node examples/calendar/records/check.cjs
