"""Score all named results before any post-score language change."""
from pathlib import Path
from collections import defaultdict
import sys

base = Path(__file__).resolve().parent
truth, roll = {}, {}
for line in (base/"CHECKLIST.md").read_text().splitlines():
    if not line.startswith("| ") or not line[2].isdigit():
        continue
    card, reading, lead, silent, earn, final = [x.strip().replace("—","") for x in line.split("|")[1:-1]]
    truth[card,reading] = (lead.replace(", ",""), silent.replace(", ",""), "K" if earn=="Yes" else "")
    roll[card] = final
assert len(truth)==15 and len(roll)==9
if sys.argv[1:]==["--roll"]:
    seen={}
    for line in sys.stdin:
        card, label, result = line.strip().split("|")
        assert label == "Roll" and card not in seen
        seen[card] = result
    assert seen == roll
    print("All nine dispositions from the revised document agree with Roll.")
    print(" · ".join(c+" "+seen[c] for c in roll))
    sys.exit()

got = defaultdict(dict)
for line in sys.stdin:
    kind, card, reading, lead, silent, earn = line.rstrip("\n").split("|")
    assert (card,reading) not in got[kind]
    got[kind][card,reading] = lead, silent, earn
assert len(got) == 5
for kind, rows in got.items():
    assert rows.keys() == truth.keys()
    counts = [sum(rows[k][j] == truth[k][j] for k in truth) for j in range(3)]
    print(f"{kind} — Lead {counts[0]}/15 · Silence {counts[1]}/15 · Earn {counts[2]}/15")
    if kind=="original":
        assert rows==truth
    else:
        assert rows!=truth
        bad = [c+"."+r if r else c for (c,r),row in rows.items() if row!=truth[c,r]]
        print("  Distinguished by "+", ".join(bad))
print("Roll has no expression in the frozen register. Direct coverage 0/9.")
