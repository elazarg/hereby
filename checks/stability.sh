#!/usr/bin/env bash
# The default needs only the reference toolchain and Python.
set -euo pipefail
cd "$(dirname "$0")/.."
reader=false
legacy=false
external=false
research=false
israel=()
while (( $# )); do
  case "$1" in
    --reader) reader=true ;;
    --legacy) legacy=true ;;
    --external) external=true ;;
    --research) research=true ;;
    --israel)
      if (( $# < 2 )) || [[ "$2" == --* ]]; then echo '--israel expects a repository path' >&2; exit 2; fi
      israel=(--israel "$2")
      shift ;;
    --all) reader=true; legacy=true; external=true; research=true ;;
    *) echo "usage: bash checks/stability.sh [--reader] [--legacy] [--external] [--research] [--israel REPO] [--all]" >&2; exit 2 ;;
  esac
  shift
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
python3 -B examples/issues/check.py "${israel[@]}"
python3 -B lawbooks/us-constitution/edition.py
python3 -B examples/constitution/check.py
python3 -B examples/constitution/challenges.py

if "$legacy"; then
  bash checks/compare.sh
fi
if "$reader"; then
  node checks/components.cjs
  node checks/test-snapshot.cjs
  node checks/edition.cjs
  python3 -B views/audit.py
  node views/check-explore.cjs
  node views/check-reader.cjs
  python3 -B examples/constitution/view.py
  node examples/constitution/browser.cjs
  python3 -B views/constitution/build.py
  node views/constitution/check.cjs
fi
if "$external"; then
  python3 -B examples/calendar/compare.py --check
fi
if "$research"; then
  bash experiments/bitsets/check.sh
  bash experiments/confidence/check.sh
fi
