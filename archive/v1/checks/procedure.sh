#!/usr/bin/env bash
# Trials 06–09, including 06b. Registers, testimony and office procedures.
set -euo pipefail
source "$(dirname "$0")/common.sh"
setup Law.Across Law.Protocol Law.Memory Law.Archive Law.Endpoints Law.Probes Law.Units Law.Transcript

printf 'Replaying trial 06.\n'
d=trials/06
check_outputs "$d" Control First Revision Memory
"$leanbin" --run cli/Process.lean check trials/04/desk.rules trials/05/desk.fields "$d/referral.steps" | diff -u "$d/referral.steps" -
"$leanbin" --run cli/Process.lean review trials/04/desk.rules trials/05/desk.fields "$d/referral.steps" holder "no reply" > "$tmpdir/referral.txt"
grep -F "Closure available — refer to the panel" "$tmpdir/referral.txt"
"$leanbin" --run cli/Process.lean --sorts review trials/05/revised.rules trials/05/will.fields "$d/indirect.steps" A no > "$tmpdir/gate.txt"
grep -F 'Open — Ask "intent record"' "$tmpdir/gate.txt"
"$leanbin" --run cli/Register.lean "$d/default.rules" "$d/empty.fields" "$d/default.window" 31 29 > "$tmpdir/gap.txt"
test "$(grep -c 'Downstream effects unresolved' "$tmpdir/gap.txt")" = 2
"$leanbin" --run cli/Register.lean "$d"/qualification.{rules,fields,window} 111 111 > "$tmpdir/fees.txt"
test "$(grep -c '9.2 effect' "$tmpdir/fees.txt")" = 2
"$leanbin" --run "$d/Export.lean" | python3 -B "$d/explorer.py" --stdin > "$tmpdir/silence.html"

printf 'Checking the public handoff after review.\n'
"$leanbin" --run trials/06b/Test.lean | tee "$tmpdir/ports.txt"
diff -u trials/06b/check.txt "$tmpdir/ports.txt"
"$leanbin" --run cli/Register.lean trials/06b/{default.rules,competing.fields,default.window} 30 30 > "$tmpdir/full.txt"
test "$(grep -c 'conclusive as admitted' "$tmpdir/full.txt")" = 2
if grep -q 'may permit change' "$tmpdir/full.txt"; then exit 1; fi

printf 'Replaying trial 07.\n'
d=trials/07
check_outputs "$d" Control First Revision
"$leanbin" --run cli/Evidence.lean "$d"/grant.{rules,record,statements} 2 2 > "$tmpdir/grant.txt"
grep -F '2/4 retained records' "$tmpdir/grant.txt"
"$leanbin" --run cli/Archive.lean "$d"/estate.{rules,record} "$d/new-order.archive" 4 6 > "$tmpdir/dated.txt"
test "$(grep -c 'Keeps "listed only"' "$tmpdir/dated.txt")" = 2

printf 'Replaying trial 08.\n'
d=trials/08
"$leanbin" --run "$d/First.lean" > "$tmpdir/baseline.txt"
diff -u "$d/baseline.txt" "$tmpdir/baseline.txt"
head -1 "$tmpdir/baseline.txt"
python3 -B "$d/paired.py" | diff -u "$d/pairs.md" -
python3 -B "$d/score.py" | tee "$tmpdir/score.txt"
diff -u "$d/first.txt" "$tmpdir/score.txt"
"$leanbin" --run "$d/Revision.lean" | tee "$tmpdir/revision8.txt"
diff -u "$d/revision.txt" "$tmpdir/revision8.txt"
"$leanbin" --run "$d/Revision.lean" table | diff -u "$d/table.txt" -
"$leanbin" --run "$d/Boundary.lean" | tee "$tmpdir/edges.txt"
diff -u "$d/boundary.txt" "$tmpdir/edges.txt"
"$leanbin" --run trials/07/Export.lean | python3 -B "$d/explorer.py" --stdin > "$tmpdir/reader.html"
for answers in YNY YNN 'YN?'; do
  "$leanbin" --run cli/Probe.lean "$d/notice.rules" "$answers" >> "$tmpdir/check-draft.txt"
done
grep -F 'Disagreement — Both, letter receipts [3, 4]' "$tmpdir/check-draft.txt"
grep -F 'Agreement on all 24' "$tmpdir/check-draft.txt"
grep -F 'Unresolved.' "$tmpdir/check-draft.txt"

printf 'Replaying trial 09.\n'
d=trials/09
check_outputs "$d" Control First Revision
"$leanbin" --run cli/Office.lean export trials/07/grant.{rules,record} "$d/file.office" | diff -u "$d/public.table" -
"$leanbin" --run cli/Groups.lean check "$d"/units.{rules,record,office} "$d/four.view" | diff -u "$d/four.view" -
"$leanbin" --run cli/Groups.lean route "$d"/units.{rules,record,office} "$d"/{both,four}.view | diff -u "$d/both-to-four.txt" -
"$leanbin" --run cli/Groups.lean use "$d/four.table" 10 "pay HA" > "$tmpdir/replay.txt"
grep -F 'set to "Hana" — no' "$tmpdir/replay.txt"
"$leanbin" --run "$d/Export.lean" | python3 -B "$d/explorer.py" --stdin > "$tmpdir/handoff.html"
