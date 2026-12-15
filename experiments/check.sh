#!/usr/bin/env bash
# Additional checks at the interfaces of the live library and the experiments.
set -euo pipefail
cd "$(dirname "$0")/.."
lake build Law.AuditReport Law.BookSupport Law.Strategy Law.Questions
for example in uniformity/Boundaries uniformity/Compare filing/Check; do
  lake env lean --run "experiments/$example.lean"
done
