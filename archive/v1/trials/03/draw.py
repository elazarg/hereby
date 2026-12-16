"""Run from the project root, with --freeze exactly once before the draw."""
from hashlib import sha256
from pathlib import Path
import sys

here = Path("trials/03")
files = ["Law/Rules.lean", "Law/English.lean", "Law/Draft.lean", "Law/Inquiry.lean",
         "Law/Delegation.lean", "Lab.lean", "lab", "trials/03/draw.py",
         "trials/03/PROTOCOL.md", "trials/03/Control.lean", "trials/03/OldCase.lean"]
files += sorted(str(p) for p in Path("examples").iterdir() if p.is_file())
manifest = "".join(f"{sha256(Path(f).read_bytes()).hexdigest()}  {f}\n" for f in files)
if sys.argv[1:] == ["--freeze"]:
    with (here / "frozen.sha256").open("x") as handle:
        handle.write(manifest)
elif sys.argv[1:] or (here / "frozen.sha256").read_text() != manifest:
    sys.exit("The frozen files differ.")
for scope, low, count in [("FRE 803", 1, 8), ("UNIDROIT 2.2", 2, 9)]:
    print(scope, low + int(sha256((scope+"\n"+manifest).encode()).hexdigest(), 16) % count)
