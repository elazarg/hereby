#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
lake build Law.AuditReport Law.Explanation
lake env lean --run experiments/instances/Reader.lean "${1:?pass an HTML output path}" \
  experiments/limits/orders.book experiments/filing/office.book
