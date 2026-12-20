#!/usr/bin/env bash
# Run after lake build law. Replay saved and live results with plain Node.
set -euo pipefail
cd "$(dirname "$0")/.."
node checks/test-snapshot.cjs
node checks/test-domains.cjs
node checks/test-correspondence.cjs
node checks/edition.cjs
node examples/decision/impact/test.cjs
node examples/calendar/records/check.cjs
