#!/usr/bin/env bash
# Additional checks at the interfaces of the live library and the experiments.
set -euo pipefail
cd "$(dirname "$0")/.."
source checks/common.sh
setup Law.Steps Law.AuditReport Law.Explanation Law.BookSupport Law.Modal.Strategy Law.Modal.Procedure Law.Protocol
for example in uniformity/Boundaries uniformity/Compare filing/Check induction/Proof applicability/Check \
    composition/Register composition/Boundaries structure/Check quantities/Check quantification/Check reports/Check instances/Check \
    evidence/Check evidence/Transfer promises/Check identity/Check identity/Index calculations/Check steps/Check impact/Check; do
  "$leanbin" --run "experiments/$example.lean"
done
"$leanbin" --run experiments/handoff/Check.lean --matrix | python3 -B experiments/handoff/compare.py
python3 -B experiments/induction/regression.py quick
python3 -B experiments/applicability/cases.py
python3 -B experiments/turns/build.py --check
