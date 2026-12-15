"""Replay the reviewed tree or a pre-revision language.
A byte can be shared across editions until the author changes it."""
import argparse
from hashlib import sha256
from pathlib import Path
import shutil
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
EDITIONS = ("09", "10", "11", "11b", "12", "13", "23")


def manifest(edition):
    if edition == "23":
        return root/"trials/23/language.sha256"
    if edition == "11b":
        return root/"trials/11/revised.sha256"
    if edition == "09":
        return root/"history/09/SHA256"
    return root/"trials"/edition/"frozen.sha256"


def sources(edition, preserve=()):
    for line in manifest(edition).read_text().splitlines():
        digest, name = line.split(maxsplit=1)
        path = Path(name)
        if path.is_absolute() or ".." in path.parts or ".lake" in path.parts:
            raise ValueError(name)
        # The retired external report was never a build or scoring input.
        # Keep its digest in the original manifest without distributing the report.
        if edition == "10" and name == "reviews/09/FABLE.md":
            print("Edition 10 omits the retired review report.")
            continue
        old = root/"history"/edition/"sources"/(name+".orig")
        src = old if old.is_file() else root/path
        if not src.exists() and len(path.parts) == 1:
            folder = {".lean": "cli", ".md": "docs", "": "history/launchers"}.get(path.suffix)
            if folder:
                src = root/folder/path
        if not src.is_file() or sha256(src.read_bytes()).hexdigest() != digest:
            raise SystemExit(f"Missing original for {name}. Restore the previous bytes at {old}.")
        if src != old and (name in preserve or str(src.relative_to(root)) in preserve):
            old.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(src, old)
        yield src, path


def restore(edition, dest):
    for src, name in sources(edition):
        target = dest / name
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src, target)
    if edition == "23":
        shutil.copytree(root/"trials/23", dest/"trials/23",
                        ignore=shutil.ignore_patterns("__pycache__"))
    if edition == "11b":
        # The revision digest pins changed library code. The Lake configuration
        # and Lean version are inherited from the same trial's first freeze.
        for src, name in sources("11"):
            if name.name in ("lakefile.toml","lake-manifest.json","lean-toolchain"):
                shutil.copy2(src,dest/name)
    if edition in ("12", "13"):
        trial = root/"trials"/edition
        manifests = ["blind.sha256","first.sha256","score.sha256"]
        if edition == "12":
            manifests.append("reading.sha256")
        for m in manifests:
            subprocess.run(["sha256sum","--quiet","-c",m],cwd=trial,check=True)
            for line in (trial/m).read_text().splitlines():
                name = line.split(maxsplit=1)[1]
                shutil.copy2(trial/name,dest/"trials"/edition/name)
    if edition in ("11","11b"):
        trial = root/"trials/11"
        manifests = ["blind.sha256","first.sha256","reading.sha256","comparison.sha256"]
        if edition == "11b":
            manifests += ["bonus.sha256","transfer.sha256"]
        for m in manifests:
            subprocess.run(["sha256sum","--quiet","-c",m],cwd=trial,check=True)
            for line in (trial/m).read_text().splitlines():
                name = line.split(maxsplit=1)[1]
                shutil.copy2(trial/name,dest/"trials/11"/name)
    if edition == "10":
        trial = root/"trials/10"
        for m in ("first.sha256","reading.sha256"):
            subprocess.run(["sha256sum","--quiet","-c",m],cwd=trial,check=True)
            for line in (trial/m).read_text().splitlines():
                name = line.split(maxsplit=1)[1]
                shutil.copy2(trial/name, dest/"trials/10"/name)
        subprocess.run(["sha256sum","--quiet","-c","trials/10/checklist.sha256"],cwd=root,check=True)
        shutil.copy2(trial/"CHECKLIST.md", dest/"trials/10/CHECKLIST.md")


def replay(edition, dest):
    restore(edition, dest)
    if not (dest/"lean-toolchain").is_file() or not (dest/"lakefile.toml").is_file():
        raise SystemExit("Missing pinned Lake project for replay")
    def run(*cmd, **kw):
        return subprocess.run(cmd, cwd=dest, check=True, **kw)
    if edition == "23":
        run("bash", "trials/23/check.sh", "results")
        return
    if edition == "09":
        run("bash","check.sh")
        return
    if edition == "11b":
        run("lake","build","Law.Across")
        run("python3","-B","trials/11/bonus.py",".")
        raw = run("lake","env","lean","--run","trials/11/Revision.lean",".",
                  *[f"b{i}" for i in range(10,15)],stdout=subprocess.PIPE)
        score = run("python3","-B","trials/11/bonus.py",input=raw.stdout,stdout=subprocess.PIPE)
        if score.stdout != (dest/"trials/11/transfer.txt").read_bytes():
            raise SystemExit("trial 11 transfer score differs")
        print("Trial 11 follow-up before counting reproduced.")
        return
    if edition in ("12", "13"):
        trial = dest/"trials"/edition
        if edition == "12":
            run("lake","build","Law.Projection")
            run("python3","-B","trials/12/radio.py",".")
            inputs = ["."]
        else:
            run("lake","build","Law.Hebrew")
            run("python3","-B","trials/13/cases.py",".")
            inputs = [f"case{i}.evidence" for i in range(10)]
        raw = run("lake","env","lean","--run",trial/"First.lean",*inputs,stdout=subprocess.PIPE)
        if sha256(raw.stdout).hexdigest() != (trial/"outputs.sha256").read_text().split()[0]:
            raise SystemExit(f"trial {edition} first traces differ")
        score = run("python3","-B",trial/"score.py",input=raw.stdout,stdout=subprocess.PIPE)
        if score.stdout != (trial/"first.txt").read_bytes():
            raise SystemExit(f"trial {edition} first score differs")
        print(f"Trial {edition} frozen traces and score reproduced.")
        return
    run("lake","build","Law.Framework")
    if edition == "11":
        run("python3","-B","trials/11/cards.py",".")
        first = run("lake","env","lean","--run","trials/11/First.lean",".",stdout=subprocess.PIPE)
        if first.stdout != (dest/"trials/11/first.txt").read_bytes():
            raise SystemExit("trial 11 first outputs differ")
        score = run("python3","-B","trials/11/score.py",stdout=subprocess.PIPE)
        if score.stdout != (dest/"trials/11/first-score.txt").read_bytes():
            raise SystemExit("trial 11 first score differs")
        print("Trial 11 frozen outputs and score reproduced.")
        return
    run("python3","-B","trials/10/cards.py",".")
    outputs = run("lake","env","lean","--run","trials/10/First.lean",".",capture_output=True)
    score = run("python3","-B","trials/10/score.py",input=outputs.stdout,stdout=subprocess.PIPE)
    if score.stdout != (dest/"trials/10/first.txt").read_bytes():
        raise SystemExit("trial 10 first score differs")
    print("Trial 10 frozen score reproduced.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("edition", choices=(*EDITIONS, "all"))
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--verify",action="store_true")
    group.add_argument("--restore",type=Path, metavar="NEW_DIRECTORY")
    group.add_argument("--preserve",nargs="+",metavar="PATH")
    args = parser.parse_args()
    if args.restore and args.edition == "all":
        parser.error("--restore needs a single edition")
    for edition in EDITIONS if args.edition == "all" else (args.edition,):
        if args.verify or args.preserve:
            n = sum(1 for _ in sources(edition, args.preserve or ()))
            print(f"Edition {edition} verified, {n} files.")
        elif args.restore:
            args.restore.mkdir()
            restore(edition, args.restore)
        else:
            with tempfile.TemporaryDirectory(prefix=f"law-{edition}-") as tmp:
                replay(edition, Path(tmp))
