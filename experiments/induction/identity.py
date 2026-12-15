"""Probe same-domain slots of input facts. Answer sensitivity is not a legal verdict."""
import argparse
from collections import Counter
import json
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "trials/23"))
from check import HERE, metadata, require, verify


def assess(paths, lines, detail):
    counts = Counter()
    books = set()
    for path, line in zip(paths, lines, strict=True):
        unit = str(path.relative_to(HERE).with_suffix(""))
        spec = metadata(path.with_suffix(".json"))

        def answers(hits):
            return sorted(row for row in hits if row[0] in spec["queries"])

        for pair in json.loads(line):
            books.add(unit)
            counts["pairs"] += 1
            counts["equal"] += pair["equal"]
            if "case" not in pair:
                continue
            counts["distinct"] += 1
            before = answers(pair.pop("original"))
            require(before == sorted(spec["cases"][pair["case"]]), f"control failed in {unit}")
            for kind in ("equalLeft", "equalRight", "swap"):
                altered = pair.pop(kind)
                if isinstance(altered, dict):
                    require("rejected" in altered, "unexpected refusal")
                    status = "rejected"
                else:
                    altered = answers(altered)
                    status = "unchanged" if before == altered else "changed"
                counts[kind, status] += 1
                if detail:
                    print(json.dumps(dict(book=unit, **pair_info(pair), edit=kind, status=status,
                                          before=before, after=altered), ensure_ascii=False), file=detail)
    print(f"{counts['pairs']} same-domain input pairs in {len(books)} books, "
          f"{counts['equal']} with equal values, {counts['distinct']} with distinct values")
    for kind in ("equalLeft", "equalRight", "swap"):
        print(kind, *(f"{counts[kind, s]} {s}" for s in ("changed", "unchanged", "rejected")))


def pair_info(pair):
    return {k: pair[k] for k in ("predicate", "roles", "input", "case")}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--detail", type=argparse.FileType("w"), help="save one JSON line per edit")
    args = parser.parse_args()
    verify(HERE / "corpus.sha256")
    paths = sorted(HERE.glob("*/*.book"))
    subprocess.run(["lake", "build", "Law.Hebrew"], cwd=ROOT, check=True)
    result = subprocess.run(["lake", "env", "lean", "--run", Path(__file__).with_name("Identity.lean"),
                             *paths], cwd=ROOT, text=True, stdout=subprocess.PIPE, check=True)
    assess(paths, result.stdout.splitlines(), args.detail)
