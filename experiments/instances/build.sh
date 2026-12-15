#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
lake build Law.Explanation Law.AuditReport
lake env lean --run experiments/instances/Reader.lean "${1:?pass an HTML output path}" \
  experiments/instances/{groups,display}.book trials/23/treaties/consent.book \
  trials/23/oceania/repair.book examples/il/gift/{gift.ruleset,family.evidence}
