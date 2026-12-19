#!/usr/bin/env bash
# Run the reference checks locally. No experiment or deployment is required.
set -euo pipefail
cd "$(dirname "$0")/.."
reader=false
legacy=false
external=false
for arg in "$@"; do
  case "$arg" in
    --reader) reader=true ;;
    --legacy) legacy=true ;;
    --external) external=true ;;
    --all) reader=true; legacy=true; external=true ;;
    *) echo "usage: bash checks/stability.sh [--reader] [--legacy] [--external] [--all]" >&2; exit 2 ;;
  esac
done

# The case runner also supports a developer-supplied LAW override. For a
# release check use the same local executable as the other suites.
export LAW="$PWD/.lake/build/bin/law"
lake build law
lake test
python3 -B cases/test_runner.py
python3 -u -B cases/check.py --no-build --strict
python3 -B examples/decision/check.py
python3 -B examples/calendar/check.py
python3 -B examples/environment/check.py
python3 -B examples/issues/check.py
python3 -B lawbooks/us-constitution/edition.py
python3 -B examples/constitution/check.py

if "$legacy"; then
  bash checks/compare.sh
fi
if "$reader"; then
  node checks/components.cjs
  node checks/test-snapshot.cjs
  python3 -B views/audit.py
  node views/check-explore.cjs
  node views/check-reader.cjs
  python3 -B examples/constitution/view.py
  node examples/constitution/browser.cjs
fi
if "$external"; then
  python3 -B examples/calendar/compare.py --check
fi
