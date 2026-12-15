"""Print a standalone offline explorer using the actual Lean review tables."""
from pathlib import Path
import json
import subprocess
import sys

folder = Path(__file__).resolve().parent
if len(sys.argv) == 1:
    subprocess.run(["lake", "build", "Law.Reasons"], cwd=folder.parents[1],
                   stdout=sys.stderr, check=True)
    raw = subprocess.check_output(
        ["lake", "env", "lean", "--run", "trials/03/Explain.lean", "--json"],
        cwd=folder.parents[1])
elif sys.argv[1:] == ["--stdin"]:
    raw = sys.stdin.buffer.read()
else:
    sys.exit("usage: python3 trials/03/explorer.py > explore.html")

data = json.loads(raw)
n = len(data["keys"])
assert n == len(data["initial"]) == 11
assert [d["name"] for d in data["drafts"]] == ["recollection", "split", "amended"]
for draft in data["drafts"]:
    assert len(draft["index"]) == 2**n
    # Verify the bit order used by the browser against the exported reasons.
    for i, entry in enumerate(draft["index"]):
        row = dict(zip(data["keys"], map(bool, map(int, format(i, f"0{n}b")))))
        support = [any(all(row[key] == value for key, value in reason)
                       for reason in reasons) for reasons in draft["reasons"]]
        assert support == list(map(bool, draft["dict"][entry]))
payload = json.dumps(data, separators=(",", ":")).replace("<", "\\u003c")
template = (folder / "explorer.template.html").read_text()
assert template.count("/*LEAN_DATA*/") == 1
print(template.replace("/*LEAN_DATA*/", payload))
