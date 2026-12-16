"""Check the compiled watch against a direct calculation and attach a local UI."""
from itertools import product
import json
from pathlib import Path
import re
import subprocess
import sys
from tempfile import TemporaryDirectory
from cards import items

d = Path(__file__).resolve().parent
root = d.parents[1]

def direct(entries):
    flares = {x[0]: (x[2],x[3],x[4],int(x[5])) for x in entries if ":" in x}
    flashes = [(x[0],x[1],int(x[2])) for x in entries if ":" not in x]
    lead, silence, witnesses = [], [], []
    for label,(keeper,quay,channel,t) in flares.items():
        if min(s for _,q,_,s in flares.values() if q==quay) != t:
            continue
        lead.append(label)
        if any(q==quay and c==channel and t < s <= t+2 for q,c,s in flashes):
            continue
        silence.append(label)
        if keeper=="K":
            witnesses.append(label)
    return sorted(lead), sorted(silence), sorted(witnesses)

if sys.argv[1:]==["--stdin"]:
    data=json.load(sys.stdin)
elif len(sys.argv)==1:
    with TemporaryDirectory() as tmp:
        subprocess.run(["lake","build","Law.Framework"],cwd=root,stdout=sys.stderr,check=True)
        subprocess.run([sys.executable,"-B",d/"cards.py",tmp],check=True)
        data=json.loads(subprocess.check_output(
            ["lake","env","lean","--run","trials/10/Revision.lean",tmp,"json"],cwd=root))
else:
    sys.exit("python3 -B trials/10/explorer.py > cards.html")
assert len(data)==len(items)==9
for (idx,text),c in zip(items,data):
    assert c["number"]==int(idx)
    parts=[] if idx=="1" else re.findall(r"\{[^}]+\}|[^\s]+",text)
    choices=[p[1:-1].split(" | ") for p in parts if p.startswith("{")]
    fixed=[p for p in parts if not p.startswith("{")]
    c["fixed"]=fixed
    c["choices"]=choices
    c["text"]=text
    db=list(product(*choices))
    assert len(c["rows"])==len(db)
    for row, chosen in zip(c["rows"],db):
        assert [val[0] for _,val in row["marks"]]==list(chosen)
        row["events"]=fixed+list(chosen)
        lead,silence,witnesses=direct(row["events"])
        assert lead==row["lead"] and silence==row["silence"]
        assert row["earns"]==(["K"] if witnesses else [])
        row["witnesses"]=witnesses
    assert len(c["outcomes"])==2**len(db)
    for mask,v in enumerate(c["outcomes"]):
        flags=[bool(r["witnesses"]) for i,r in enumerate(c["rows"]) if mask & (1<<i)]
        assert v == (None if not flags else "Pay" if all(flags) else "Hold" if any(flags) else "Refuse")
    assert c["decision"]==c["outcomes"][-1]
template=(d/"explorer.template.html").read_text()
assert template.count("__CARDS__")==1
print(template.replace("__CARDS__",json.dumps(data,ensure_ascii=False,separators=(",",":")).replace("<",r"\u003c")))
