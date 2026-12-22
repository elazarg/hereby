#!/usr/bin/env bash
# [SAMPLE=transfer.json] check-words.sh JOURNAL BOOK_NUMBER LINES   Validate one annotator's lines and read them back.
cd "$(dirname "$0")"
SAMPLE=${SAMPLE:-sample.json}
book=$(python3 -c "import json,sys;print(json.load(open('$SAMPLE'))[int(sys.argv[1])-1]['book'])" "$2")
for l in he en; do node words.mjs "$3" "$SAMPLE" --book "$2" --text "$1/$book/text.he.txt" --print $l; done
