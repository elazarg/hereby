#!/usr/bin/env bash
# Run after `lake build law`. The checks do not depend on each other, and six
# run at a time.
cd "$(dirname "$0")"
set -o pipefail
pids=()
room(){ while (( $(jobs -rp | wc -l) >= 6 )); do sleep .2; done; }
room; node fuzz.mjs 1500 7 & pids+=($!)
room; node test_contract.mjs & pids+=($!)
room; node test_outputs.mjs | tail -1 & pids+=($!)
room; node test_scope.mjs & pids+=($!)
room; node test_collisions.mjs & pids+=($!)
for k in 0 1 2; do room; node test_fidelity.mjs $k 3 & pids+=($!); done
room; node test_names.mjs & pids+=($!)
room; node model/compare.mjs & pids+=($!)
room; node model/compare-bailees.mjs & pids+=($!)
for b in used-car bailees 'lost-property en' 'lost-property he'; do room; node model/addresses.mjs $b & pids+=($!); done
room; node model/run-cases.mjs & pids+=($!)
room; node model/run-cases.mjs lost-property & pids+=($!)
room; node test_cases.mjs & pids+=($!)
for b in lost-property used-car; do room; node future.mjs $b 30 & pids+=($!); done
room; node test_tables.mjs & pids+=($!)
room; node identities.mjs model/lost-property.law model/lost-property.identities | tail -1 & pids+=($!)
room; node test_identities.mjs & pids+=($!)
room; node test_presumed.mjs & pids+=($!)
room; node model/unused.mjs & pids+=($!)
for k in 0 1 2 3 4 5; do room; node model/unused.mjs lost-property $k/6 & pids+=($!); done
failed=0
for p in "${pids[@]}"; do wait "$p" || failed=1; done
exit $failed
