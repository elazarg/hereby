#!/usr/bin/env bash
# Trials 12–13. Round trips and execution in English and Hebrew.
set -euo pipefail
source "$(dirname "$0")/common.sh"
setup Law.AuditReport Law.Steps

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
# Boundary compares book counts with the revised trial 11 market cases.
python3 -B trials/11/bonus.py "$tmpdir" --revised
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
