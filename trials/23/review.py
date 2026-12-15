"""Add independently written challenges as readings, without editing the books."""
import argparse
from collections import defaultdict
import json
from pathlib import Path
from tempfile import TemporaryDirectory
from check import HERE, assess, execute, metadata, require, unique, verify


def challenge_sets():
    groups = defaultdict(list)
    for path in sorted(HERE.glob("*/challenge.txt")):
        for card in json.loads(path.read_text(), object_pairs_hook=unique):
            require(card["reason"] and card["url"].startswith("http"), "unsourced challenge")
            groups[card["unit"]].append(card)
    return groups


def append(spec, source, cards):
    spec = {**spec, "cases": dict(spec["cases"])}
    for card in cards:
        block = card["reading"].strip()
        header, _, _ = block.partition("\n")
        require(header.startswith('Reading "') and header.endswith('"'), "bad reading header")
        name = header[len('Reading "'):-1]
        require(name and name not in spec["cases"], "duplicate or missing reading name")
        spec["cases"][name] = card["expected"]
        source = source.rstrip() + "\n\n" + block + "\n"
    return spec, source


def review(first=False, fiction=False, results=None):
    groups = {k: v for k, v in challenge_sets().items() if k.startswith("fiction-") == fiction}
    require(len(groups) == (11 if fiction else 12) and all(len(g) == 2 for g in groups.values()),
            "missing challenge books or readings")
    jobs = {}
    with TemporaryDirectory() as tmp:
        for unit, cards in groups.items():
            path = HERE / (unit + ".book")
            original = HERE / "first" / (unit.replace("/", "-") + ".original")
            if first and original.exists():
                path = original
            spec, text = append(metadata(HERE / (unit + ".json")), path.read_text(), cards)
            out = Path(tmp) / (unit.replace("/", "-") + ".book")
            out.write_text(text)
            jobs[out] = (unit, spec)
        runs = execute(list(jobs))
    diffs = []
    for (unit, spec), run in zip(jobs.values(), runs, strict=True):
        if results is not None:
            originals = metadata(HERE / (unit + ".json"))["cases"]
            results[unit] = {name: hits for name, hits in run.get("rows", {}).items()
                             if name not in originals}
        for stage, error in assess(spec, run):
            diffs.append([unit, stage, error])
    print(f"{sum(map(len, groups.values()))} challenges on {len(groups)} books. Differences found {len(diffs)}")
    for diff in diffs:
        print(*diff)
    return diffs


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    verify(HERE / "language.sha256")
    results = {}
    expected = json.loads((HERE / "first/result.json").read_text())
    print("Before repair")
    require(review(first=True) == expected, "first result changed")
    print("After repair")
    require(not review(results=results), "challenge discrepancy")
    print("Fiction added separately")
    require(not review(fiction=True, results=results), "fiction discrepancy")
    if args.output:
        args.output.write_text(json.dumps(results, ensure_ascii=False, indent=2) + "\n")
