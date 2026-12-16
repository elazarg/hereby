#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
lake build Law.AuditReport Law.Explanation
lake env lean --run experiments/instances/Reader.lean "${1:?provide output HTML path}" \
  experiments/identity/{orders,grants}.{book,queries}
