"""Run from the repository root with Python 3.10+ and the pinned Lean toolchain."""
import argparse
from collections import Counter, defaultdict
import csv
import difflib
import hashlib
import json
import os
from pathlib import Path
import subprocess
import tempfile

import contrasts

HERE = Path(__file__).resolve().parent
CORPUS = contrasts.CORPUS
BOOKS = sorted(CORPUS.glob("*/*.book"))
RESULTS = HERE / "results"


def check(condition, why):
    if not condition:
        raise ValueError(why)


def book_id(p):
    return p.relative_to(CORPUS).with_suffix("").as_posix()


def metadata(p):
    return json.loads(p.with_suffix(".json").read_text())


def verify():
    check(len(BOOKS) == 73, "corpus size")
    for line in (CORPUS / "corpus.sha256").read_text().splitlines():
        digest, name = line.split("  ", 1)
        check(hashlib.sha256(Path(name).read_bytes()).hexdigest() == digest, name)


def execute(folder):
    subprocess.run(["lake", "build", "Law.AuditReport"], check=True)
    os.environ["LEAN_PATH"] = subprocess.check_output(["lake", "env", "printenv", "LEAN_PATH"], text=True).strip()
    lean = subprocess.check_output(["lake", "env", "which", "lean"], text=True).strip()
    # Batches bound process memory. One result per book in argument order.
    for i in range(3):
        with (folder / f"{i}.jsonl").open("w") as f:
            subprocess.run([lean, "--run", HERE / "Sweep.lean", *BOOKS[i::3]], stdout=f, check=True)
    with (folder / "shapes.jsonl").open("w") as f:
        subprocess.run([lean, "--run", HERE / "Shape.lean", *BOOKS], stdout=f, check=True)
    args = [json.dumps([str(p), metadata(p)["queries"]], ensure_ascii=False) for p in BOOKS]
    with (folder / "mutations.jsonl").open("w") as f:
        subprocess.run([lean, "--run", HERE / "Mutate.lean", *args], stdout=f, check=True)
    (folder / "probes.json").write_text(json.dumps(contrasts.run(lean), ensure_ascii=False, indent=2))


def dependencies(data, queries):
    graph = defaultdict(set)
    for rule in data["rules"]:
        graph[rule["head"][0]].update(call for _, call in rule["tests"] if call)
    for head, names in data["computed"]:
        graph[head[0]].update(names)  # opaque evaluator, conservatively follow its entire interface
    reachable = set(queries)
    todo = list(queries)
    while todo:
        name = todo.pop()
        for call in graph[name] - reachable:
            reachable.add(call)
            todo.append(call)
    return reachable


def projected_gaps(gaps, queries):
    return {tuple(a): keys for a, keys in gaps if a[0] in queries}


def inspect(p, data, mutations, shapes):
    key, spec = book_id(p), metadata(p)
    qs = set(spec["queries"])
    reachable = dependencies(data, qs)
    check(set(shapes) == {r["head"][0] for r in data["rules"]}, key)
    calculated = {a[0] for a, _ in data["computed"]}
    profiles = {}
    for q in spec["queries"]:
        nodes = dependencies(data, [q])
        ops = {op for n in nodes & shapes.keys() for op in shapes[n]["ops"]}
        if nodes & calculated:
            ops.add("calculation")
        profiles[q] = dict(ops=sorted(ops), copy=shapes.get(q, {}).get("copy"))
    check([r["reading"] for r in data["rows"]] == list(spec["cases"]), key)
    check(qs <= ({r["head"][0] for r in data["rules"]} | {a[0] for a, _ in data["computed"]}), key)
    inputs = {a[0]: dict(name=a[0], roles=a[1:], varying=v, single=k, size=n, used=a[0] in reachable)
              for a, v, k, n in data["inputs"]}
    evidence = defaultdict(Counter)
    queries = defaultdict(set)
    gap_rows = gap_atoms = lost_keys = 0
    for row in data["rows"]:
        title = row["reading"]
        expected = {tuple(a) for a in spec["cases"][title]}
        actual = {tuple(a) for a in row["outputs"] if a[0] in qs}
        check(expected == actual, (key, title, actual ^ expected))
        gaps = projected_gaps(row["gaps"], qs)
        gap_rows += bool(gaps)
        gap_atoms += len(gaps)
        lost_keys += sum(None in keys for keys in gaps.values())
        facts = {tuple(a) for a in row["facts"]}
        seen = set()
        for lost, added, delta in row["changes"]:
            name = (lost or added)[0]
            inp = inputs[name]
            check((not lost or tuple(lost) in facts) and (not added or tuple(added) not in facts),
                  (key, title, lost, added))
            check(bool(lost and added) == bool(inp["single"]), (key, name))
            cell = tuple(added or lost)
            check(cell not in seen, (key, title, cell))
            seen.add(cell)
            c = evidence[name]
            c["edits"] += 1
            if isinstance(delta, str):
                c["rejected"] += 1
                continue
            c["accepted"] += 1
            removed, gained, grounds, new_gaps = delta
            removed = [a for a in removed if a[0] in qs]
            gained = [a for a in gained if a[0] in qs]
            changed = {a[0] for a in removed + gained}
            if changed:
                check(inp["used"], (key, name, "unexpected influence"))
                c["changed"] += 1
                c["replacement" if lost and added else "drop" if lost else "insert"] += 1
                for q in changed:
                    queries[q].add(name)
                witness = dict(reading=title, removed=lost, added=added, lost=removed, gained=gained)
                # Prefer small deletion examples, then the first such example in source order.
                priority = (added is not None, len(removed) + len(gained))
                if priority < inp.get("priority", (True, float("inf"))):
                    inp.update(priority=priority, witness=witness)
            elif new_gaps is not None and projected_gaps(new_gaps, qs) != gaps:
                c["gap_only"] += 1
            elif qs.intersection(grounds):
                c["grounds_only"] += 1
            else:
                c["internal" if grounds else "unchanged"] += 1
        expected_edits = sum(x["size"] - (sum(a[0] == n for a in facts) if x["single"] else 0)
                             for n, x in inputs.items())
        check(len(seen) == expected_edits, (key, title, "incomplete sweep"))
    totals = Counter()
    for name, info in inputs.items():
        counts = evidence[name]
        info.pop("priority", None)
        info.update(counts)
        totals.update(counts)
    counts = Counter(e["status"] for e in mutations["edits"])
    check(not (set(counts) - {"authored", "invalid", "deletion", "survives"}), (key, counts))
    stats = dict(book=key, fit=spec["fit"], readings=len(data["rows"]), queries=len(qs),
                 answers=len(data["rows"])*len(qs), open_readings=gap_rows,
                 open_tuples=gap_atoms, missing_keys=lost_keys,
                 inputs=len(inputs), reachable=sum(x["used"] for x in inputs.values()),
                 influential=sum(bool(x.get("changed")) for x in inputs.values()),
                 sensitive_queries=len(queries),
                 flags_only=sum(not x["ops"] for x in profiles.values()),
                 copies=sum(bool(x["copy"]) for x in profiles.values()), mutants=sum(counts.values()),
                 **{k: counts[k] for k in ("invalid", "authored", "deletion", "survives")},
                 **{k: totals[k] for k in ("edits", "accepted", "rejected", "changed", "drop",
                                           "insert", "replacement", "gap_only", "grounds_only", "internal", "unchanged")})
    check(stats["accepted"] == sum(stats[k] for k in ("changed", "gap_only", "grounds_only", "internal", "unchanged")), key)
    return dict(stats=stats, profiles=profiles, inputs=list(inputs.values()),
                mutations=mutations["edits"], queries={q: sorted(queries[q]) for q in spec["queries"]})


def table(path, rows):
    with path.open("w", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=list(rows[0]), lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)


def export(folder, books, probes):
    folder.mkdir(exist_ok=True)
    table(folder / "books.csv", [b["stats"] for b in books])
    table(folder / "queries.csv", [
        dict(book=b["stats"]["book"], query=q, operations="|".join(shape["ops"]) or "flags only",
             exact_copy=shape["copy"], influential_inputs=json.dumps(b["queries"][q], ensure_ascii=False))
        for b in books for q, shape in b["profiles"].items()])
    table(folder / "inputs.csv", [
        dict(book=b["stats"]["book"], name=x["name"], varying=x["varying"], reachable=x["used"],
             **{k: x.get(k, 0) for k in ("edits", "accepted", "rejected", "changed", "drop", "insert",
                                        "replacement", "gap_only", "grounds_only", "internal", "unchanged")},
             witness=json.dumps(x.get("witness"), ensure_ascii=False))
        for b in books for x in b["inputs"]])
    table(folder / "conditions.csv", [
        dict(book=b["stats"]["book"], label=e["label"], position=e["index"]+1, condition=e["condition"],
             outcome=e["status"], witness=json.dumps(e["witness"], ensure_ascii=False))
        for b in books for e in b["mutations"]])
    (folder / "contrasts.json").write_text(json.dumps(probes, ensure_ascii=False, indent=2) + "\n")


def score(folder, output, html=None):
    sweep = {}
    for i in range(3):
        lines = (folder / f"{i}.jsonl").read_text().splitlines()
        sweep.update(zip(BOOKS[i::3], map(json.loads, lines), strict=True))
    mutations = [json.loads(line) for line in (folder / "mutations.jsonl").read_text().splitlines()]
    shapes = map(json.loads, (folder / "shapes.jsonl").read_text().splitlines())
    books = [inspect(p, sweep[p], m, s) for p, m, s in zip(BOOKS, mutations, shapes, strict=True)]
    probes = json.loads((folder / "probes.json").read_text())
    export(output, books, probes)
    totals = Counter()
    totals["deletion_records"] = sum(m["deletions"] for m in mutations)
    totals["rejected_deletions"] = sum(m["rejected"] for m in mutations)
    for b in books:
        totals.update({k: v for k, v in b["stats"].items() if isinstance(v, int)})
    print(dict(totals))
    if html:
        render(output, html)


def render(folder, html):
    def rows(name):
        with (folder / (name+".csv")).open(newline="") as f:
            yield from csv.DictReader(f)

    catalog = {book_id(p): p for p in BOOKS}
    books = {}
    for stats in rows("books"):
        key = stats["book"]
        path = catalog[key]
        spec = metadata(path)
        books[key] = dict(stats=stats, inputs=[], queries=[], conditions=[],
                          title=spec["title"], jurisdiction=spec["jurisdiction"], question=spec["question"],
                          limits=spec["limits"], scope=spec["scope"], source=path.read_text().split("\n\nEvidence")[0])
    for name in ("inputs", "queries", "conditions"):
        for row in rows(name):
            for field in ("witness", "influential_inputs"):
                if field in row:
                    row[field] = json.loads(row[field])
            books[row["book"]][name].append(row)
    probes = json.loads((folder / "contrasts.json").read_text())
    # Display the actual declaration changes between tested encodings.
    # Withholding facts alone leaves no change in the rule text.
    for key, target, worlds, variants in contrasts.grids():
        cases = [p for p in probes if p["book"] == key]
        baseline = variants[0][1].splitlines()
        for case, (label, header) in zip(cases, variants, strict=True):
            check(case["variant"] == label and case["target"] == target and
                  case["counts"]["worlds"] == len(worlds), (key, label))
            lines = difflib.unified_diff(baseline, header.splitlines(), n=1, lineterm="")
            case["changes"] = list(lines)[2:]
    payload = json.dumps(dict(books=books, probes=probes), ensure_ascii=False,
                         separators=(",", ":")).replace("<", "\\u003c")
    html.write_text((HERE / "reader.html").read_text().replace("/*RESULTS*/", payload))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--html", type=Path, help="also build a self-contained reader")
    parser.add_argument("--write", action="store_true", help="replace the tracked results instead of checking")
    parser.add_argument("--saved", action="store_true", help="build from committed tables without rerunning Lean")
    args = parser.parse_args()
    verify()
    if args.saved:
        if not args.html or args.write:
            parser.error("--saved requires --html and excludes --write")
        render(RESULTS, args.html)
        raise SystemExit
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        execute(root)
        output = RESULTS if args.write else root / "results"
        score(root, output, args.html)
        if not args.write:
            for p in output.iterdir():
                check(p.read_bytes() == (RESULTS / p.name).read_bytes(), f"changed result in {p.name}")
