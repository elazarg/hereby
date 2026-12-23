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
python3 -B checks/test-cli.py
if "$research"; then python3 -B checks/test-backends.py --sat; else python3 -B checks/test-backends.py; fi
python3 -B cases/test_runner.py
python3 -u -B cases/check.py --no-build --strict
python3 -B examples/limits/check.py
python3 -B examples/decision/check.py
python3 -B examples/calendar/check.py
python3 -B examples/environment/check.py
python3 -B examples/issues/check.py "${israel[@]}"
python3 -B examples/challenges/check.py
if "$research"; then examples/relations/check.sh; else examples/relations/check.sh --reference; fi

if "$legacy"; then
  bash checks/compare.sh
fi
if "$reader"; then
  node checks/components.cjs
  bash checks/interchange.sh
  python3 -B cases/replay.py
  python3 -B checks/reader.py --collection --browser
  node views/check-explore.cjs
  node views/check-answer.cjs
  node views/check-reader.cjs
  node examples/reading/trial.cjs
  node views/check-interview.cjs
fi
if "$external"; then
  python3 -B examples/calendar/compare.py --check
fi
if "$research"; then
  python3 -B experiments/drafting/check.py
  lake env lean -DautoImplicit=false -DwarningAsError=true experiments/judgments/Majority.lean
  python3 -B experiments/judgments/check.py
  python3 -B experiments/populations/check.py
  python3 -B experiments/access/check.py
  bash experiments/interaction/check.sh
  python3 -B experiments/invariance/check.py
  bash experiments/bitsets/check.sh
  bash experiments/observations/run.sh --check
  lake env lean --run experiments/scale/Estimate.lean
  bash experiments/scale/check.sh
  python3 -B experiments/scale/check-diagram.py
  bash experiments/confidence/check.sh
fi
