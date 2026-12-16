#!/usr/bin/env bash
# Trials 14–22. History, property, articles, catalogs and compatibility.
set -euo pipefail
source "$(dirname "$0")/common.sh"
setup Law.AuditReport Law.Steps

printf "Testing trial 14.\n"
python3 -B trials/14/check.py "$leanbin"

printf "Testing trial 15.\n"
"$leanbin" --run trials/15/Controls.lean
python3 -B trials/15/score.py "$leanbin" | tee "$tmpdir/score15"
diff -u trials/15/first.txt "$tmpdir/score15"

printf "Testing trial 16.\n"
"$leanbin" --run trials/16/Controls.lean

printf "Testing trial 17.\n"
"$leanbin" --run trials/17/Controls.lean
python3 -B trials/17/show.py

printf "Testing trial 18.\n"
python3 -B trials/18/show.py

printf "Testing trial 19.\n"
"$leanbin" --run trials/19/Portable.lean
python3 -B trials/19/check.py

printf "Testing trial 20.\n"
python3 -B trials/20/check.py

printf "Testing trial 21.\n"
"$leanbin" -o "$tmpdir/Cases.olean" trials/21/Cases.lean
"$leanbin" --run trials/21/Controls.lean
"$leanbin" --run trials/21/Occurrences.lean
"$leanbin" --run trials/21/Priority.lean
# The conflict checks use the sixth watch record in the book format.
python3 -B trials/12/prepare.py "$tmpdir"
python3 -B trials/21/check.py "$leanbin" "$tmpdir/6.evidence"

printf "Testing trial 22.\n"
"$leanbin" --run trials/22/Check.lean
