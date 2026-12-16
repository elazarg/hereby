from pathlib import Path
from hashlib import sha256
import sys

d = Path("trials/09")
expected = "555c6934a83c77b395885c5691c53b3487e5a96803a26386979399fb290e783f"
files = ["Law/"+s+".lean" for s in ("Rules","English","Draft","Relations","Inquiry",
    "Alternatives","Fields","Questions","Earliest","Probes","Testimony","Statements",
    "Archive","Continuations","Office","Transfer")]
files += ["Office.lean","office","trials/07/grant.rules","trials/07/grant.record",
    "trials/07/grant.statements","trials/08/notice.rules"]
files += [str(d/x) for x in ("freeze.py","PROTOCOL.md","Control.lean","development.txt",
    "file.office","amend.office","desk.office","queue.rules","queue.record","queue.office","public.table")]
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
