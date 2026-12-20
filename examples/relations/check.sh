#!/bin/sh
set -eu
cd "$(dirname "$0")"
export LAW=${LAW:-../../.lake/build/bin/law}
python3 -B roles.py --check
"$LAW" concepts returns/desk.parts returns/open.parts >/dev/null
"$LAW" verify returns/desk.parts
"$LAW" verify returns/desk.parts returns/desk.contract
if [ "${1:-}" = "--reference" ]; then exit 0; fi
for backend in sat diagram; do
    for fixture in example returns/desk; do
        "$LAW" --backend "$backend" verify "$(dirname "$fixture")/open.parts"
        "$LAW" --backend "$backend" verify "$fixture.parts"
        "$LAW" --backend "$backend" verify "$fixture.parts" "$fixture.contract"
    done
done
