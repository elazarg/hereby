"""Independent partition refinement and a standalone paired-state viewer."""
from pathlib import Path
import json
import subprocess
import sys

d = Path(__file__).resolve().parent
root = d.parents[1]
if sys.argv[1:] == ["--stdin"]:
    models = json.load(sys.stdin)
elif len(sys.argv) == 1:
    subprocess.run(["lake", "build", "Law.Routes"], cwd=root, check=True, stdout=sys.stderr)
    models = json.loads(subprocess.check_output(
        ["lake","env","lean","--run","trials/09/Export.lean"],cwd=root))
else:
    sys.exit("python3 -B trials/09/explorer.py > explore.html")

def classify(items):
    names = {}
    return [names.setdefault(x, len(names)) for x in items]

def refine(m):
    files, codes, small = m["original"], m["codes"], m["states"]
    signatures = [tuple(x["report"]) for x in files]
    prior = classify(signatures)
    sizes = [len(set(prior))]
    while True:
        step = classify((signatures[i], tuple((reply, prior[j]) for reply,j in x["edges"]))
                        for i,x in enumerate(files))
        if prior == step:
            break
        prior = step
        sizes.append(len(set(prior)))
    assert prior == classify(codes)
    assert len(set(codes)) == len(small) == sizes[-1]
    assert set(codes) == set(range(len(small)))
    for i,n in enumerate(files):
        assert len(n["edges"]) == len(m["menu"])
        assert n["report"] == small[codes[i]]["report"]
        assert [[r,codes[j]] for r,j in n["edges"]] == small[codes[i]]["edges"]
    m["depths"] = sizes

for m in models:
    refine(m)
both, four, payroll, queue, file, amend, balances_only, answer_only, silent = models
assert [m["key"] for m in models] == ["both","four","payroll","queue","file","amend","balancesOnly","answerOnly","silent"]
assert [m["depths"] for m in models] == [[3,30],[2,14,16],[64,80],[1,2,4,8],[2,3],[2,4],[3,8],[2,4,5],[1]]
assert both["values"] == four["values"] == payroll["values"]
for i,items in enumerate(both["values"]):
    x = dict(items)
    n = 5 - sum(x["yes "+z] and x["pay "+z] for z in ("HA","HB"))
    assert [s.split(" — ")[1] for s in both["original"][i]["report"]] == [str(n),"5"]
    assert four["original"][i]["report"][0].endswith("— yes" if n>=4 else "— no")
    for p,a in enumerate(both["menu"]):
        k = a[4:]
        legal = not x[a] and (k!="HA" or x["unrefused HA"])
        for m in (both,four,payroll):
            reply,j = m["original"][i]["edges"][p]
            assert reply == ("recorded" if legal else None)
            assert dict(m["values"][j]) == ({**x,a: True} if legal else x)

# Paired control. The sole change is the information returned on each edge.
for a,b in ((both,balances_only),(four,answer_only),(queue,silent)):
    assert a["values"] == b["values"] and a["menu"] == b["menu"]
    for src,dst in zip(a["original"],b["original"]):
        assert src["report"] == dst["report"]
        assert dst["edges"] == [["attempt received",j] for _,j in src["edges"]]

counts, thresholds = [], []
for row in both["values"]:
    x = dict(row)
    approved = {k for k in ("HA","HB") if x["yes "+k]}
    paid = {k for k in ("HA","HB") if x["pay "+k]}
    future = tuple(sorted(approved - paid))
    counts.append((5-len(approved & paid),future))
    thresholds.append(future if len(approved) == 2 else None)
assert classify(counts) == classify(balances_only["codes"])
assert classify(thresholds) == classify(answer_only["codes"])

template = (d/"explorer.template.html").read_text()
assert template.count("__TABLES__") == 1
print(template.replace("__TABLES__",json.dumps(models,ensure_ascii=False,separators=(",",":")).replace("<",r"\u003c")))
