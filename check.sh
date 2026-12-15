#!/usr/bin/env bash
# The recorded trials run on the reviewed edition and on the live library.
set -euo pipefail
cd "$(dirname "$0")"
run_history() {
  python3 -B history/replay.py all
}
case "$*" in
  --history) run_history; exit 0 ;;
  --live) python3 -B history/replay.py all --verify ;;
  "") run_history ;;
  *) echo 'usage: bash check.sh [--history|--live]' >&2; exit 2 ;;
esac
printf 'Testing the current library against the earlier examples.\n'
bash trials/01/check.sh
lake build Law.AuditReport Law.Replication Law.Framework Law.Units Law.Transcript Law.Handoff Law.Archive Law.Endpoints Law.Probes Law.Register Law.Protocol Law.Memory Law.Inquiry Law.Delegation Law.Reasons Law.Earliest Law.Edits Law.Review
tmpdir="$(mktemp -d)"
trap 'rm -f "$tmpdir"/*; rmdir "$tmpdir"' EXIT
root="$PWD"
export LEAN_PATH="$tmpdir:$(lake env printenv LEAN_PATH)"
leanbin="$(lake env which lean)"
cp experiments/Schemas.lean trials/02/{Combine,Score}.lean "$tmpdir"
cp trials/02/First.lean "$tmpdir/TrialTwo.lean"
cd "$tmpdir"
"$leanbin" -o Schemas.olean Schemas.lean
"$leanbin" -o TrialTwo.olean TrialTwo.lean
"$leanbin" Score.lean | tee first.txt
diff -u "$root/trials/02/first.txt" first.txt
"$leanbin" -o Combine.olean Combine.lean >combined.txt
diff -u "$root/trials/02/combined.txt" combined.txt
head -2 combined.txt
cd "$root"
"$leanbin" --run trials/03/Control.lean > "$tmpdir/dev3.txt"
"$leanbin" --run trials/03/OldCase.lean >> "$tmpdir/dev3.txt"
diff -u trials/03/development.txt "$tmpdir/dev3.txt"
cat "$tmpdir/dev3.txt"
"$leanbin" --run trials/03/First.lean | tee "$tmpdir/first3.txt"
diff -u trials/03/first.txt "$tmpdir/first3.txt"
"$leanbin" --run trials/03/Agency.lean
"$leanbin" --run trials/03/Explain.lean
"$leanbin" --run trials/03/Explain.lean --json | python3 -B trials/03/explorer.py --stdin > "$tmpdir/explorer.html"
printf 'import Law.Reasons\n#print axioms Law.Reasons.irreducible\n' > "$tmpdir/Axioms.lean"
"$leanbin" "$tmpdir/Axioms.lean"
sample=trials/03/recollection
"$leanbin" --run cli/Lab.lean check "$sample.law" | diff -u "$sample.law" -
"$leanbin" --run cli/Lab.lean check examples/grounds.law | diff -u examples/grounds.law -
"$leanbin" --run cli/Lab.lean review trials/03/agency.{law,case} > "$tmpdir/agency.txt"
test "$(grep -c 'Supported in 1/2' "$tmpdir/agency.txt")" = 2
"$leanbin" --run cli/Lab.lean compare "$sample.law" trials/03/amended.law "$sample.case" > "$tmpdir/diff.txt"
grep -F 'Support changed in 4/8' "$tmpdir/diff.txt"
"$leanbin" --run cli/Lab.lean trace examples/delegation.log > "$tmpdir/trace.txt"
"$leanbin" --run cli/Why.lean "$sample.law" trials/03/all.case > "$tmpdir/reasons.txt"
test "$(grep -c '  • ' "$tmpdir/reasons.txt")" = 4
printf 'Replaying trial 04.\n'
"$leanbin" --run trials/04/Control.lean | tee "$tmpdir/controls4.txt"
diff -u trials/04/development.txt "$tmpdir/controls4.txt"
cp trials/04/First.lean "$tmpdir/TrialFour.lean"
(cd "$tmpdir" && "$leanbin" -o TrialFour.olean TrialFour.lean)
"$leanbin" --run trials/04/First.lean | tee "$tmpdir/first4.txt"
diff -u trials/04/first.txt "$tmpdir/first4.txt"
"$leanbin" trials/04/Revision.lean | tee "$tmpdir/revision4.txt"
diff -u trials/04/revision.txt "$tmpdir/revision4.txt"
for sample in desk bgb il; do
  "$leanbin" --run cli/Relate.lean check "trials/04/$sample.rules" | diff -u "trials/04/$sample.rules" -
  "$leanbin" --run cli/Audit.lean edits "trials/04/$sample.rules" "trials/04/$sample.record" >> "$tmpdir/edits.txt"
done
diff -u trials/10/live-edits.txt "$tmpdir/edits.txt"
"$leanbin" --run cli/Relate.lean review trials/04/desk.{rules,record} > "$tmpdir/desk.txt"
grep -F 'No single tuple in all records.' "$tmpdir/desk.txt"
"$leanbin" --run cli/Audit.lean check trials/04/revised.rules | diff -u trials/04/revised.rules -
"$leanbin" --run cli/Audit.lean review trials/04/revised.rules trials/04/il.record > "$tmpdir/review.txt"
grep -F 'No supported result.' "$tmpdir/review.txt"
"$leanbin" --run trials/04/Export.lean | python3 -B trials/04/explorer.py --stdin > "$tmpdir/exercise.html"
printf 'Replaying trial 05.\n'
"$leanbin" --run trials/05/Control.lean | tee "$tmpdir/controls5.txt"
diff -u trials/05/development.txt "$tmpdir/controls5.txt"
cp trials/05/First.lean "$tmpdir/TrialFive.lean"
(cd "$tmpdir" && "$leanbin" -o TrialFive.olean TrialFive.lean)
"$leanbin" --run trials/05/First.lean | tee "$tmpdir/first5.txt"
diff -u trials/05/first.txt "$tmpdir/first5.txt"
"$leanbin" trials/05/Revision.lean | tee "$tmpdir/revision5.txt"
diff -u trials/05/revision.txt "$tmpdir/revision5.txt"
"$leanbin" --run cli/Fields.lean check trials/05/gdpr.{rules,fields} | diff -u trials/05/gdpr.fields -
"$leanbin" --run cli/Fields.lean plan trials/05/gdpr.{rules,fields} member tuples > "$tmpdir/plan.txt"
test "$(grep -c 'worst case 2' "$tmpdir/plan.txt")" = 2
"$leanbin" --run cli/Decide.lean --sorts check trials/05/revised.rules trials/05/will.fields > "$tmpdir/pair.txt"
cat trials/05/revised.rules trials/05/will.fields | diff -u "$tmpdir/pair.txt" -
printf '1\n' | "$leanbin" --run cli/Decide.lean --sorts ask trials/05/revised.rules trials/05/will.fields member grounds > "$tmpdir/path.txt"
grep -F '2 compatible records. 6110(c)(1) signing' "$tmpdir/path.txt"
"$leanbin" --run trials/05/Export.lean | python3 -B trials/05/explorer.py --stdin > "$tmpdir/questions.html"
printf 'Replaying trial 06.\n'
d=trials/06
for test in Control First Revision Memory; do
  out=${test,,}
  if [[ "$test" == Control ]]; then out=development; fi
  "$leanbin" --run "$d/$test.lean" | tee "$tmpdir/$out-06.txt"
  diff -u "$d/$out.txt" "$tmpdir/$out-06.txt"
done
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
for test in Control First Revision; do
  out=${test,,}
  if [[ "$test" == Control ]]; then out=development; fi
  "$leanbin" --run "$d/$test.lean" | tee "$tmpdir/$out-07.txt"
  diff -u "$d/$out.txt" "$tmpdir/$out-07.txt"
done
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
for test in Control First Revision; do
  out=${test,,}
  if [[ "$test" == Control ]]; then out=development; fi
  "$leanbin" --run "$d/$test.lean" > "$tmpdir/$out-09.txt"
  diff -u "$d/$out.txt" "$tmpdir/$out-09.txt"
  tail -6 "$d/$out.txt"
done
"$leanbin" --run cli/Office.lean export trials/07/grant.{rules,record} "$d/file.office" | diff -u "$d/public.table" -
"$leanbin" --run cli/Groups.lean check "$d"/units.{rules,record,office} "$d/four.view" | diff -u "$d/four.view" -
"$leanbin" --run cli/Groups.lean route "$d"/units.{rules,record,office} "$d"/{both,four}.view | diff -u "$d/both-to-four.txt" -
"$leanbin" --run cli/Groups.lean use "$d/four.table" 10 "pay HA" > "$tmpdir/replay.txt"
grep -F 'set to "Hana" — no' "$tmpdir/replay.txt"
"$leanbin" --run "$d/Export.lean" | python3 -B "$d/explorer.py" --stdin > "$tmpdir/handoff.html"
printf 'Replaying trial 10.\n'
d=trials/10
sha256sum --quiet -c "$d/checklist.sha256"
(cd "$d" && sha256sum --quiet -c first.sha256 && sha256sum --quiet -c reading.sha256)
"$leanbin" --run "$d/Control.lean" trials/0*/*.rules trials/0*/*.record trials/0*/*.case > "$tmpdir/controls.txt"
diff -u "$d/development.txt" "$tmpdir/controls.txt"
tail -7 "$tmpdir/controls.txt"
"$leanbin" --run cli/Register.lean check "$d/quay.framework" | diff -u "$d/quay.framework" -
"$leanbin" --run cli/Register.lean "$d/quay.framework" 9 9 | grep -F '"Roll" — "Pay"'
"$leanbin" --run cli/Register.lean "$d/quay.framework" 9 8 | grep -F '"Roll" — unresolved'
python3 -B "$d/cards.py" "$tmpdir"
"$leanbin" --run "$d/First.lean" "$tmpdir" | python3 -B "$d/score.py" | tee "$tmpdir/first10.txt"
diff -u "$d/first.txt" "$tmpdir/first10.txt"
"$leanbin" --run "$d/Revision.lean" "$tmpdir" | python3 -B "$d/score.py" --roll | tee "$tmpdir/revision10.txt"
diff -u "$d/revision.txt" "$tmpdir/revision10.txt"
"$leanbin" --run "$d/Revision.lean" "$tmpdir" json | python3 -B "$d/explorer.py" --stdin > "$tmpdir/quay.html"
"$leanbin" --run "$d/Extra.lean" | tee "$tmpdir/extra10.txt"
diff -u "$d/extra.txt" "$tmpdir/extra10.txt"
printf 'Replaying trial 11.\n'
d=trials/11
(cd "$d"; for m in blind reading first comparison bonus transfer; do sha256sum --quiet -c "$m.sha256"; done)
python3 -B "$d/watch.py" "$tmpdir"
"$leanbin" --run "$d/Occurrence.lean" "$tmpdir" | tee "$tmpdir/occurrence.txt"
diff -u "$d/occurrence.txt" "$tmpdir/occurrence.txt"
python3 -B "$d/cards.py" "$tmpdir"
"$leanbin" --run "$d/First.lean" "$tmpdir" | diff -u "$d/first.txt" -
python3 -B "$d/score.py" | diff -u "$d/first-score.txt" -
python3 -B "$d/generate.py" "$tmpdir" > "$tmpdir/jobs"
mapfile -t cards < "$tmpdir/jobs"
cmp "$tmpdir/m3.framework" "$d/market.framework"
"$leanbin" --run cli/Register.lean check "$d/market.framework" | diff -u "$d/market.framework" -
"$leanbin" --run cli/Register.lean "$d/market.framework" | grep -F 'Return — 3 (crowns)'
sed '/Across readings under/,$d' trials/10/quay.framework > "$tmpdir/attached.framework"
cat "$d/roll.rules" >> "$tmpdir/attached.framework"
"$leanbin" --run cli/Register.lean check "$tmpdir/attached.framework" | diff -u "$tmpdir/attached.framework" -
"$leanbin" --run cli/Register.lean "$tmpdir/attached.framework" 9 9 | grep -F 'Roll all — "Pay" for "K"'
"$leanbin" --run "$d/Revision.lean" "$tmpdir" "${cards[@]}" > "$tmpdir/results.jsonl"
python3 -B "$d/compare.py" < "$tmpdir/results.jsonl" | tee "$tmpdir/judgments"
diff -u "$d/revision.txt" "$tmpdir/judgments"
"$leanbin" --run "$d/Control.lean" "$tmpdir" | tee "$tmpdir/ctrl11.txt"
diff -u "$d/control.txt" "$tmpdir/ctrl11.txt"
python3 -B "$d/bonus.py" "$tmpdir"
"$leanbin" --run "$d/Revision.lean" "$tmpdir" b{10..14} | python3 -B "$d/bonus.py" | diff -u "$d/transfer.txt" -
python3 -B "$d/bonus.py" "$tmpdir" --revised
cmp "$tmpdir/b13.framework" "$d/majority.framework"
"$leanbin" --run "$d/Revision.lean" "$tmpdir" b{10..14} split > "$tmpdir/extra.jsonl"
python3 -B "$d/majority.py" < "$tmpdir/extra.jsonl" | tee "$tmpdir/counts.txt"
diff -u "$d/majority.txt" "$tmpdir/counts.txt"
"$leanbin" --run "$d/Counting.lean" | tee "$tmpdir/proofs11.txt"
diff -u "$d/counting.txt" "$tmpdir/proofs11.txt"
python3 -B "$d/explorer.py" "$tmpdir/results.jsonl" "$tmpdir/extra.jsonl" > "$tmpdir/market.html"
printf 'Replaying trial 12.\n'
d=trials/12
(cd "$d"; for m in blind reading first score; do sha256sum --quiet -c "$m.sha256"; done)
python3 -B "$d/prepare.py" "$tmpdir"
"$leanbin" --run "$d/Control.lean" "$tmpdir" | tee "$tmpdir/ctrl12.txt"
diff -u "$d/control.txt" "$tmpdir/ctrl12.txt"
python3 -B "$d/radio.py" "$tmpdir"
cmp "$tmpdir/r3.evidence" "$d/radio.evidence"
"$leanbin" --run "$d/First.lean" "$tmpdir" > "$tmpdir/12.jsonl"
sha256sum --quiet -c "$d/outputs.sha256" < "$tmpdir/12.jsonl"
python3 -B "$d/score.py" < "$tmpdir/12.jsonl" | tee "$tmpdir/12-score"
diff -u "$d/first.txt" "$tmpdir/12-score"
"$leanbin" --run Book.lean check "$d/radio.ruleset" "$d/radio.evidence" > "$tmpdir/radio.short"
"$leanbin" --run Book.lean expand "$d/radio.ruleset" "$d/radio.evidence" > "$tmpdir/radio.long"
"$leanbin" --run Book.lean shorten "$tmpdir/radio.long" | diff -u "$tmpdir/radio.short" -
"$leanbin" --run Book.lean run "$tmpdir/radio.short" > "$tmpdir/short.run"
"$leanbin" --run Book.lean run "$tmpdir/radio.long" | diff -u "$tmpdir/short.run" -
"$leanbin" --run Book.lean expand "$d/market.ruleset" "$d/market.evidence" > "$tmpdir/market.long"
"$leanbin" --run Book.lean expand "$d/quay.ruleset" "$tmpdir/6.evidence" > "$tmpdir/quay.long"
python3 -B "$d/size.py" "$tmpdir" | tee "$tmpdir/sizes"
diff -u "$d/size.txt" "$tmpdir/sizes"
"$leanbin" --run "$d/Boundary.lean" "$tmpdir"
python3 -B "$d/explorer.py" "$tmpdir/12.jsonl" > "$tmpdir/radio.html"
printf 'Replaying trial 13.\n'
d=trials/13
example=examples/il/gift
(cd "$d"; for m in blind first score; do sha256sum --quiet -c "$m.sha256"; done)
python3 -B "$d/current.py" "$tmpdir"
"$leanbin" --run "$d/First.lean" "$example/intervals.evidence" | python3 -B "$d/intervals.py"
"$leanbin" --run "$d/First.lean" "$example/family.evidence" | python3 -B "$d/family.py"
"$leanbin" --run "$d/First.lean" "$tmpdir"/case{0..9}.evidence > "$tmpdir/13.jsonl"
python3 -B "$d/score.py" < "$tmpdir/13.jsonl" | tee "$tmpdir/score13"
diff -u "$d/first.txt" "$tmpdir/score13"
"$leanbin" --run "$d/First.lean" "$tmpdir"/control{0..9}.evidence | python3 -B "$d/controls.py"
"$leanbin" --run "$d/Surface.lean" "$tmpdir"
"$leanbin" --run Book.lean --en expand "$example/gift.ruleset" "$example/promise.evidence" > "$tmpdir/gift.en"
"$leanbin" --run Book.lean --he shorten "$tmpdir/gift.en" > "$tmpdir/gift.he"
{ cat "$example/gift.ruleset"; echo; cat "$example/promise.evidence"; } | diff -u - "$tmpdir/gift.he"
"$leanbin" --run Book.lean run "$tmpdir/gift.he" | grep -F '"רשות החזרה תלויה בגרסה"'
"$leanbin" --run "$d/First.lean" "$example"/{promise,violin}.evidence > "$tmpdir/gifts.jsonl"
python3 -B "$d/explorer.py" "$tmpdir/gifts.jsonl" > "$tmpdir/gift.html"
python3 -B trials/14/check.py "$leanbin"
printf "Testing trial 15.\n"
"$leanbin" --run trials/15/Controls.lean
python3 -B trials/15/score.py "$leanbin" | tee "$tmpdir/score15"
diff -u trials/15/first.txt "$tmpdir/score15"
printf "Testing trial 16.\n"
"$leanbin" --run trials/16/Controls.lean
"$leanbin" --run trials/17/Controls.lean
python3 -B trials/17/show.py
python3 -B trials/18/show.py
"$leanbin" --run trials/19/Portable.lean
python3 -B trials/19/check.py
python3 -B trials/20/check.py
printf "Testing trial 21.\n"
"$leanbin" -o "$tmpdir/Cases.olean" trials/21/Cases.lean
"$leanbin" --run trials/21/Controls.lean
"$leanbin" --run trials/21/Occurrences.lean
"$leanbin" --run trials/21/Priority.lean
python3 -B trials/21/check.py "$leanbin" "$tmpdir/6.evidence"
"$leanbin" --run trials/22/Check.lean
printf "All twenty-two trials passed.\n"
bash experiments/check.sh
