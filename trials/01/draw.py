"""Run from the project root. The filename order and bytes determine the draw."""
from pathlib import Path
from hashlib import sha256
import sys

here = Path("trials/01")
files = ["lean-toolchain", "lakefile.toml", "Law.lean", "Main.lean", "Tests.lean",
         "Law/Rules.lean", "Law/English.lean", "Law/Development.lean",
         "Law/History.lean", "trials/01/PROTOCOL.md", "trials/01/draw.py"]
manifest = "".join(f"{sha256(Path(p).read_bytes()).hexdigest()}  {p}\n" for p in files)
if sys.argv[1:] == ["--freeze"]:
    with (here / "frozen.sha256").open("x") as f:
        f.write(manifest)
elif sys.argv[1:] or (here / "frozen.sha256").read_text() != manifest:
    sys.exit("Expected the frozen development files, or --freeze before the first draw.")
for name, start, count in [("CISG", 14, 11), ("UDHR", 12, 16)]:
    seed = sha256((name + "\n" + manifest).encode()).digest()
    print(name, start + int.from_bytes(seed, "big") % count)
