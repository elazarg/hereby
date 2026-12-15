"""Verify the finite tables, attach the archived hearings, build a portable page."""
import json
import subprocess
import sys
from pathlib import Path
from score import d, edited_keys, keys, cases, oracle

root = d.parents[1]
if sys.argv[1:] == ["--stdin"]:
    data = json.load(sys.stdin)
elif len(sys.argv) == 1:
    subprocess.run(["lake","build","Law.Archive"],cwd=root,stdout=sys.stderr,check=True)
    data = json.loads(subprocess.check_output(
        ["lake","env","lean","--run","trials/07/Export.lean"],cwd=root))
else:
    sys.exit("usage: python3 -B trials/08/explorer.py > lab.html")

schedules = [[2],[2,3],[2,4],[3],[3,4],[4]]
recipients = [[],["Tal"],["Noa"],["Tal","Noa"]]
assert len(data["histories"]) == 3
for i,h in enumerate(data["histories"]):
    assert [(v["day"],v["known"]) for v in h["cells"]] == [(1,1),(2,2),(4,4),(4,6),(6,6)]
    for j,c in enumerate(h["cells"]):
        rows = c["review"]["rows"]
        outcomes = {r["hit"] for r in rows}
        assert outcomes == [{False},{True},{False,True},{i!=1},{i==2}][j]
        for r in rows:
            v = dict(r["values"])
            assert r["hit"] == (v["grounds for Mira"] and not v["Ren confirmed"])
            assert v["heard by Mira"] == (j>0)
            ids = {s[0] for s in r["support"]}
            if j==3:
                assert ("first clerk" in ids) == (i==1)
                assert ("listed only" in ids) == (i!=1)
            if j==4:
                assert not ids.intersection(["first clerk","listed only","clerical correction"])
for i,c in enumerate(data["policies"]):
    rs = c["review"]["rows"]
    assert len(rs)==[2,4,0,1,1][i]
    assert sum(r["hit"] for r in rs)==(i==1)
    assert all(r["hit"] == all(dict(r["values"]).values()) for r in rs)
assert len(data["policies"])==5

programs = {}
for block in (d/"table.txt").read_text().strip().split("\n---\n"):
    head, body = block.split("\n",1)
    key, bits = head.split("\t")
    programs[key] = (bits,body)
original = [11,9,8,17,15,14,23,21,20,5]
points = [(set(r),min(t),max(t)) for r in recipients for t in schedules]
def le(a,b):
    return all(u<=v for u,v in zip(points[a],points[b]))
catalog = {}
for line in (d/"boundary.txt").read_text().splitlines():
    if "\t" not in line:
        continue
    name,bits,qs = line.split("\t")
    probes = json.loads(qs)
    def implies(x,y):
        return le(x,y) if bits[x]=="Y" else le(y,x)
    assert len(bits)==24
    for i,bit in enumerate(bits):
        assert all(bits[j]==bit for j in range(24) if implies(i,j))
        assert any(implies(q,i) and bits[q]==bit for q in probes)
        if i in probes:
            assert not any(implies(j,i) and bits[j]==bit for j in range(24) if i!=j)
    if name in programs:
        assert programs[name][0] == "".join(bits[j] for j in original)
    catalog[name]={"bits":bits,"checks":probes}
assert len(set(v["bits"] for v in catalog.values()))==24 and len(programs)==16
sources=[line[3:] for line in (d/"source.md").read_text().splitlines() if line[0:1].isdigit()]
assert len(sources)==6
items=[]
for i,k in enumerate(keys):
    truth = " ".join(k[field] for field in ("who","time","receipts"))
    assert programs[truth][0] == oracle(k) == cases[i]
    items.append([sources[i],truth,list(edited_keys())[i]])
items.extend([
    ["Tal must receive the notice no later than every letter receipt and strictly before at least one of them.",
     "Tal intersection","Tal strict all"],
    ["Tal must receive the notice. It is timely if it is no later than every letter receipt or strictly before at least one.",
     "Tal union","Tal inclusive some"]])
data.update(dict(items=[dict(text=t,truth=catalog[goal]["bits"],draft=name,body=programs[name][1],
                             **catalog[name]) for t,goal,name in items],
                 schedules=schedules,original=original))
for x in data["items"]:
    assert (x["truth"] == x["bits"]) == all(x["truth"][i]==x["bits"][i] for i in x["checks"])
for x in data["items"][-2:]:
    assert all(x["truth"][i]==x["bits"][i] for i in original)
template=(d/"explorer.template.html").read_text()
assert template.count("/*DATA*/")==1
print(template.replace("/*DATA*/",json.dumps(data, separators=(",",":")).replace("<","\\u003c")))
