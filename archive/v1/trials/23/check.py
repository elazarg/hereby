"""Replay trial 23 with the frozen reader. Run from the repository root."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import sys
from collections import Counter

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
TEXT = "title jurisdiction citation url question scope limits fit".split()


def require(ok, reason):
    if not ok:
        raise ValueError(reason)


def verify(manifest):
    for line in manifest.read_text().splitlines():
        digest, name = line.split("  ", 1)
        require(hashlib.sha256((ROOT / name).read_bytes()).hexdigest() == digest,
                f"{name} differs from {manifest.name}")


def unique(pairs):
    obj = dict(pairs)
    require(len(obj) == len(pairs), "duplicate key in JSON")
    return obj


def metadata(path):
    spec = json.loads(path.read_text(), object_pairs_hook=unique)
    for k in TEXT:
        require(isinstance(spec.get(k), str) and spec[k].strip(), f"missing {k}")
    require(spec["url"].startswith(("https://", "http://")), "missing source link")
    require(spec["fit"] in ("direct", "conditional"), "unknown fit")
    for key in ("features", "queries"):
        items = spec[key]
        require(isinstance(items, list) and items and all(isinstance(s, str) and s for s in items)
                and len(items) == len(set(items)), f"check {key}")
    cases = spec["cases"]
    require(isinstance(cases, dict) and len(cases) >= 4, "need four named cases")
    for label, facts in cases.items():
        require(isinstance(facts, list) and all(
            isinstance(row, list) and row and row[0] in spec["queries"] and
            all(isinstance(s, str) and s for s in row) for row in facts), f"check tuples in {label}")
        require(len(set(map(tuple, facts))) == len(facts), f"duplicate expected tuple in {label}")
    return spec


def execute(paths):
    subprocess.run(["lake", "build", "Law.Hebrew"], cwd=ROOT, check=True, stdout=sys.stderr)
    result = subprocess.run(["lake", "env", "lean", "--run", HERE / "Run.lean", *paths],
                            cwd=ROOT, text=True, stdout=subprocess.PIPE, check=True)
    lines = result.stdout.splitlines()
    require(len(lines) == len(paths), f"expected one Lean response per document, got {len(lines)}")
    return [json.loads(line, object_pairs_hook=unique) for line in lines]


def assess(spec, run):
    if "stage" in run:
        return [(run["stage"], run["error"])]
    issues = []
    if run["recovery"] is not None:
        issues.append(("recovery", run["recovery"]))
    missing = set(spec["queries"]) - {o[0] for o in run["outputs"]}
    if missing:
        issues.append(("answer", f"undeclared query {sorted(missing)}"))
    diff = spec["cases"].keys() ^ run["rows"].keys()
    if diff:
        issues.append(("answer", f"unmatched case names {sorted(diff)}"))
    for label, hits in run["rows"].items():
        if label not in spec["cases"]:
            continue
        got = {tuple(h[1:]) for h in hits if h[1] in spec["queries"]}
        want = set(map(tuple, spec["cases"][label]))
        if got != want:
            issues.append(("answer", f"{label} missing {sorted(want - got)}, extra {sorted(got - want)}"))
    return issues


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("groups", nargs="*", help="optional directories under trials/23")
    parser.add_argument("--output", type=Path, help="write machine-readable results outside the corpus")
    args = parser.parse_args()
    verify(HERE / "language.sha256")
    groups = [HERE / group for group in args.groups] or sorted(p for p in HERE.iterdir() if p.is_dir() and list(p.glob("*.book")))
    paths = []
    for group in groups:
        books = sorted(group.glob("*.book"))
        require(books, f"no books in {group}")
        require({p.stem for p in books} == {p.stem for p in group.glob("*.json")},
                f"unpaired book or metadata in {group}")
        paths.extend(books)
    require(paths, "no books found")
    records = []
    failures = Counter()
    for path, run in zip(paths, execute(paths), strict=True):
        name = str(path.relative_to(HERE).with_suffix(""))
        try:
            spec = metadata(path.with_suffix(".json"))
            issues = assess(spec, run)
        except (ValueError, KeyError, TypeError) as e:
            spec, issues = {}, [("metadata", str(e))]
        failures.update(set(stage for stage, _ in issues))
        for stage, err in issues:
            print(name, stage, err, file=sys.stderr)
        records.append(dict(name=name, spec=spec, run=run, issues=issues))
    if args.output:
        args.output.write_text(json.dumps(records, ensure_ascii=False, indent=2) + "\n")
    print(f"{len(paths)} books, {sum(len(r['run'].get('rows', {})) for r in records)} settled cases")
    if failures:
        raise SystemExit(f"Books with failures by stage {dict(failures)}")
    for r in records:
        run = r["run"]
        unused = set(run["clauses"]) - {h[0] for hits in run["rows"].values() for h in hits}
        if unused:
            print(f"{r['name']} clauses never fired {sorted(unused)}")
    print("All query sets match. All books and traces recovered in expanded Hebrew and compact English.")


if __name__ == "__main__":
    main()
