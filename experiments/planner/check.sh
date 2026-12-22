#!/usr/bin/env bash
# Run after `lake build law`. The checks do not depend on each other.
cd "$(dirname "$0")"
set -o pipefail
pids=()
node fuzz.mjs 1500 7 & pids+=($!)
node test_contract.mjs & pids+=($!)
node test_outputs.mjs | tail -1 & pids+=($!)
node test_scope.mjs & pids+=($!)
node test_collisions.mjs & pids+=($!)
for k in 0 1 2; do node test_fidelity.mjs $k 3 & pids+=($!); done
node test_names.mjs & pids+=($!)
node model/compare.mjs & pids+=($!)
node model/compare-bailees.mjs & pids+=($!)
node model/addresses.mjs & pids+=($!)
node model/run-cases.mjs & pids+=($!)
node model/run-cases.mjs lost-property & pids+=($!)
node test_tables.mjs & pids+=($!)
node identities.mjs model/lost-property.law model/lost-property.identities | tail -1 & pids+=($!)
node test_identities.mjs & pids+=($!)
node test_presumed.mjs & pids+=($!)
node model/unused.mjs & pids+=($!)
for k in 0 1 2; do node model/unused.mjs lost-property $k/3 & pids+=($!); done
failed=0
for p in "${pids[@]}"; do wait "$p" || failed=1; done
exit $failed
