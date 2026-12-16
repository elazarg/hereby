from pathlib import Path
from hashlib import sha256
import sys

d = Path("trials/07")
expected = "cfa960ba7ad484e0646ccedcc3a3eee75f4e1811acc570cf769625ff786291d0"
files = ["Law/"+s+".lean" for s in ("Rules","English","Draft","Relations","Inquiry",
                                    "Alternatives","Testimony","Statements")]
files += ["Evidence.lean","evidence",*(str(d/x) for x in ("freeze.py","PROTOCOL.md","Control.lean",
    "development.txt","grant.rules","grant.record","grant.statements","correction.statements","move.statements"))]
seal = d/"frozen.sha256"
manifest = "".join(f"{sha256(Path(p).read_bytes()).hexdigest()}  {p}\n" for p in files)
if sys.argv[1:] == ["--freeze"]:
    with seal.open("x") as f:
        f.write(manifest)
elif sys.argv[1:] or seal.read_text() != manifest:
    sys.exit("frozen files changed")
if sha256((d/"CHECKLIST.md").read_bytes()).hexdigest() != expected:
    sys.exit("independent checklist changed")
print("Independent checklist verified",expected)
