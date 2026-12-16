"""Build the offline trial. Run from any directory. The only inputs are local."""
from pathlib import Path
import json
import subprocess
import sys

folder = Path(__file__).resolve().parent
if sys.argv[1:] == ["--stdin"]:
    raw = sys.stdin.buffer.read()
elif len(sys.argv) == 1:
    root = folder.parents[1]
    subprocess.run(["lake", "build", "Law.Earliest"], cwd=root, stdout=sys.stderr, check=True)
    raw = subprocess.check_output(
        ["lake", "env", "lean", "--run", "trials/04/Export.lean"], cwd=root)
else:
    sys.exit("usage: python3 trials/04/explorer.py > law-04.html")
data = json.loads(raw)

cases = data["il"]["cases"]
assert len(cases) == len({(x["time"],x["copy"],x["tal"]) for x in cases}) == 20
for x in cases:
    t = x["time"]
    tal = x["tal"]
    assert list(map(bool, x["hits"])) == [
        tal and t <= (4 if x["copy"] else 2), tal and t <= 2, not tal and t <= 2]
for name in ("desk","bgb"):
    assert len(data[name]["free"]) == 4
    assert data[name]["restricted"] == [r for r in data[name]["free"] if sum(r[0]) == 1]
assert sum(bool(r[1]) for r in data["bgb"]["other"]) == 1
template = (folder / "explorer.template.html").read_text()
assert template.count("/*TABLES*/") == 1
payload = json.dumps(data, separators=(",",":")).replace("<","\\u003c")
print(template.replace("/*TABLES*/", payload))
