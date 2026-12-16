#!/usr/bin/env bash
# Trials 02–05. Rule comparisons, witnesses and field choices.
set -euo pipefail
source "$(dirname "$0")/common.sh"
setup Law Law.Delegation Law.Reasons Law.Edits Law.Earliest Law.Review

check_revision() {
  local d="trials/$1" module="$2"
  cp "$d/First.lean" "$tmpdir/$module.lean"
  (cd "$tmpdir" && "$leanbin" -o "$module.olean" "$module.lean")
  check_outputs "$d" Control First
  "$leanbin" "$d/Revision.lean" | tee "$tmpdir/revision.txt"
  diff -u "$d/revision.txt" "$tmpdir/revision.txt"
}

printf 'Replaying trial 02.\n'
# Trial 03 imports the combined fixtures compiled in trial 02.
cp experiments/Schemas.lean trials/02/{Combine,Score}.lean "$tmpdir"
cp trials/02/First.lean "$tmpdir/TrialTwo.lean"
(
  cd "$tmpdir"
  "$leanbin" -o Schemas.olean Schemas.lean
  "$leanbin" -o TrialTwo.olean TrialTwo.lean
  "$leanbin" Score.lean | tee first.txt
  diff -u "$root/trials/02/first.txt" first.txt
  "$leanbin" -o Combine.olean Combine.lean >combined.txt
  diff -u "$root/trials/02/combined.txt" combined.txt
  head -2 combined.txt
)

printf 'Replaying trial 03.\n'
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
check_revision 04 TrialFour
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
check_revision 05 TrialFive
"$leanbin" --run cli/Fields.lean check trials/05/gdpr.{rules,fields} | diff -u trials/05/gdpr.fields -
"$leanbin" --run cli/Fields.lean plan trials/05/gdpr.{rules,fields} member tuples > "$tmpdir/plan.txt"
test "$(grep -c 'worst case 2' "$tmpdir/plan.txt")" = 2
"$leanbin" --run cli/Decide.lean --sorts check trials/05/revised.rules trials/05/will.fields > "$tmpdir/pair.txt"
cat trials/05/revised.rules trials/05/will.fields | diff -u "$tmpdir/pair.txt" -
printf '1\n' | "$leanbin" --run cli/Decide.lean --sorts ask trials/05/revised.rules trials/05/will.fields member grounds > "$tmpdir/path.txt"
grep -F '2 compatible records. 6110(c)(1) signing' "$tmpdir/path.txt"
"$leanbin" --run trials/05/Export.lean | python3 -B trials/05/explorer.py --stdin > "$tmpdir/questions.html"
