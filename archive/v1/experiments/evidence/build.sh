#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
lake build Law.Explanation Law.AuditReport
lake env lean --run experiments/instances/Reader.lean "${1:?pass an HTML output path}" \
  experiments/evidence/{undertaking,notice,authority,revocation}.book
