"""Build an offline exercise and independently verify every exported branch."""
from pathlib import Path
import json
import subprocess
import sys


def check(rows, goal, access, node, ids):
    assert node["ids"] == ids and ids
    def outcome(row):
        hits = row["hits"]
        if goal == "some":
            return bool(hits)
        return frozenset((tuple(xs), label if goal == "grounds" else "") for xs, label in hits)
    settled = len({outcome(rows[i]) for i in ids}) == 1
    if settled:
        assert node["cost"] == 0 and not node["questions"]
        return 0
    # Reconstruct all informative partitions from the selected field values.
    keys = {k for r in rows for k, _ in r["selected"]}
    partitions = {}
    for k in keys:
        values = {i: dict(rows[i]["selected"])[k] for i in ids}
        people = {x for v in values.values() for x in v}
        for x in people if access == "member" else [""]:
            groups = {}
            for i, vs in values.items():
                a = tuple(vs) if not x else (x,) if x in vs else ()
                groups.setdefault(a, []).append(i)
            if len(groups) > 1:
                partitions[(k, x)] = groups
    assert {tuple(q["q"]) for q in node["questions"]} == partitions.keys()
    totals = []
    for q in node["questions"]:
        groups = partitions[tuple(q["q"])]
        assert {tuple(e["answer"]) for e in q["edges"]} == groups.keys()
        cost = 1 + max(check(rows, goal, access, e["child"], groups[tuple(e["answer"])])
                       for e in q["edges"])
        assert q["worst"] == cost
        totals.append(cost)
    assert node["cost"] == min(totals)
    return node["cost"]


folder = Path(__file__).resolve().parent
if sys.argv[1:] == ["--stdin"]:
    raw = sys.stdin.buffer.read()
elif len(sys.argv) == 1:
    root = folder.parents[1]
    subprocess.run(["lake", "build", "Law.Review"], cwd=root, stdout=sys.stderr, check=True)
    raw = subprocess.check_output(
        ["lake", "env", "lean", "--run", "trials/05/Export.lean"], cwd=root)
else:
    sys.exit("usage: python3 trials/05/explorer.py > law-05.html")
data = json.loads(raw)
assert set(data) == {"will","raw","notice","inform","grant","shared","separate"}
for study in data.values():
    rows = study["rows"]
    assert len(study["trees"]) == 6
    for k, tree in study["trees"].items():
        check(rows, *k.split("-"), tree, list(range(len(rows))))
assert data["will"]["trees"]["grounds-member"]["cost"] == 2
assert data["grant"]["trees"]["tuples-member"]["cost"] == 0
html = (folder / "explorer.template.html").read_text()
assert html.count("/*TABLES*/") == 1
print(html.replace("/*TABLES*/", json.dumps(data, separators=(",", ":")).replace("<","\\u003c")))
