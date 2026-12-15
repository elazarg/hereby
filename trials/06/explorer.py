"""Verify the exported examples independently before embedding their data."""
import json
from pathlib import Path
import subprocess
import sys

folder = Path(__file__).resolve().parent
root = folder.parents[1]
if sys.argv[1:] == ["--stdin"]:
    data = json.load(sys.stdin)
elif len(sys.argv) == 1:
    subprocess.run(["lake", "build", "Law.Protocol", "Law.Register"], cwd=root,
                   stdout=sys.stderr, check=True)
    data = json.loads(subprocess.check_output(
        ["lake", "env", "lean", "--run", "trials/06/Export.lean"], cwd=root))
else:
    sys.exit("usage: python3 trials/06/explorer.py > law-06.html")


def examine(name, node, ids, history):
    rows = data[name]["rows"]
    assert ids and ids == node["ids"]
    allowed = {
        "referral": ["holder", "register"], "registry": ["holder", "register"],
        "unavailable": [], "direct": ["A", "B", "C", "intent record"],
        "indirect": ["A", "B", "intent record"]}[name]
    assert [m["name"] for m in node["moves"]] == [m for m in allowed if m not in history]
    assert node["routes"] == (["refer to the panel"] if history.get("holder") == "no reply" else [])
    fixed = len({frozenset(rows[i]["answer"]) for i in ids}) == 1
    prices = [[0] if fixed else [], [0] if fixed or node["routes"] else []]
    count = 1
    for move in node["moves"]:
        m = move["name"]
        blocked = (m == "register" and history.get("holder") != "refused") or (
            m == "intent record" and not (
                history.get("C") == "yes" if name == "direct" else
                all("C" in dict(rows[i]["selected"])["observers"] for i in ids)))
        assert blocked == bool(move["blocked"])
        if blocked:
            assert not move["edges"]
            continue
        key, val = {"holder": ("delivery", "Ada"), "register": ("delivery", "Ben"),
                    "intent record": ("intent showing", "S")}.get(m, ("observers", m))
        groups = {}
        for i in ids:
            answer = "yes" if val in dict(rows[i]["selected"])[key] else "no"
            groups.setdefault(answer, []).append(i)
        if m == "holder":
            groups["refused"] = ids
            if name == "referral":
                groups["no reply"] = ids
        if m == "C":
            groups["declined"] = ids
        assert {e["reply"] for e in move["edges"]} == groups.keys()
        for e in move["edges"]:
            count += examine(name, e["child"], groups[e["reply"]], {**history, m: e["reply"]})
        for g in (0, 1):
            children = [e["child"]["costs"][g] for e in move["edges"]]
            if None not in children:
                prices[g].append(1 + max(children))
    assert node["costs"] == [min(xs, default=None) for xs in prices]
    return count


assert sum(examine(n, data[n]["root"], list(range(len(data[n]["rows"]))), {})
           for n in ["registry", "referral", "unavailable", "direct", "indirect"]) == 185
for name, end in [("us", 30), ("uk", 111)]:
    us = name == "us"
    series = data[name]
    assert [(r["day"], r["through"]) for r in series["rows"]] == [
        (day, k) for day in series["days"] for k in [day, min(day, end)-1, 0]]
    for row in series["rows"]:
        day, k = row["day"], row["through"]
        assert len(row["cells"]) == (3 if us else 6)
        for i, cell in enumerate(row["cells"]):
            seen = i % 3 == 1 and day >= end
            assert cell["seen"] == ([end] if seen else [])
            if seen:
                want = ("matching event recorded", ["obligation remains"] if not us and i < 3 else [])
            elif us and day < end:
                want = ("period still open", [])
            elif k < min(day, end):
                want = ("coverage insufficient", None)
            else:
                want = ("absence established",
                        ["conclusive as admitted", "use against party prohibited"] if us else
                        ["section 9 removes obligation"])
            assert (cell["state"], cell["results"]) == want
template = (folder / "explorer.template.html").read_text()
assert template.count("/*DATA*/") == 1
print(template.replace("/*DATA*/", json.dumps(data, separators=(",", ":")).replace("<", "\\u003c")))
