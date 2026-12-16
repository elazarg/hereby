#!/usr/bin/env bash
# Trials 10–11. Watch records from trial 10 also feed the occurrence checks in trial 11.
set -euo pipefail
source "$(dirname "$0")/common.sh"
setup Law.Replication Law.Archive Law.Protocol Law.Groups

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
