"""Run the current reader on the frozen cases and on deliberately larger domains."""
from argparse import ArgumentParser
from itertools import product
from pathlib import Path
import sys
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "trials/23"))
from check import HERE, assess, execute, metadata, require, verify
from review import append, challenge_sets
from grids import GRIDS, subsets

EXAMPLES = ROOT / "examples"


def check(jobs):
    for (name, spec), run in zip(jobs.values(), execute(list(jobs)), strict=True):
        issues = assess(spec, run)
        require(not issues, f"{name}: {issues[:4]}")
        print(f"{name}: {len(spec['cases'])} exact cases and both round trips", flush=True)


def readings(text, cases):
    sections = [text.split('\n\nReading "', 1)[0]]
    for name, (facts, _) in cases.items():
        lines = [f'Reading "{name}"']
        for pred, *args in facts:
            lines.append(f'Yes "{pred}" for ' + ", ".join(f'"{a}"' for a in args))
        sections.append("\n".join(lines))
    return "\n\n".join(sections) + "\n"


def corpus(tmp):
    # Keep all original books, challenges and sweeps. The old rejection tests
    # have different expectations and run separately below.
    groups = challenge_sets()
    jobs = {}
    for path in sorted(HERE.glob("*/*.book")):
        unit = str(path.relative_to(HERE).with_suffix(""))
        spec, src = append(metadata(path.with_suffix(".json")), path.read_text(), groups.pop(unit, []))
        dest = tmp / (unit.replace("/", "-") + ".book")
        dest.write_text(src)
        jobs[dest] = unit, spec
    require(not groups and len(jobs) == 73, "changed corpus")
    require(sum(len(s["cases"]) for _, s in jobs.values()) == 549 + 46, "missing case")
    for unit, (generate, size) in GRIDS.items():
        cases = {f"grid {i}": data for i, data in enumerate(generate())}
        require(len(cases) == size, unit)
        dest = tmp / ("grid-" + unit.replace("/", "-") + ".book")
        dest.write_text(readings((HERE / (unit + ".book")).read_text(), cases))
        spec = metadata(HERE / (unit + ".json"))
        jobs[dest] = "grid " + unit, dict(spec, cases={k: v for k, (_, v) in cases.items()})
    check(jobs)


def grid(tmp):
    path = EXAMPLES / "inheritance.book"
    cases = {}
    # Independent oracle for this pedigree. Li can displace both Ora and
    # Leah, but can never displace a living Ari or Gad.
    for i, alive in enumerate(subsets("Ezra Ari Ben Leah Gad Ora Ruth Eli Li".split())):
        def first(*line):
            return [p for p in line if p in alive][:1]
        heirs = (first("Ari", "Gad", "Li", "Ora") + first("Ben", "Ruth")
                 or first("Leah", "Eli") or first("Ezra"))
        hits = [["inherits", "David", h] for h in heirs] or [["further inquiry", "David"]]
        cases[f"family {i}"] = ([("alive", p) for p in sorted(alive)], hits)
    dest = tmp / "inheritance.book"
    dest.write_text(readings(path.read_text(), cases))
    check({dest: ("three generations", dict(queries=["inherits", "check pedigree", "further inquiry"],
                                          cases={k: v for k, (_, v) in cases.items()}))})


def examples(tmp):
    jobs = {}

    def expect(path, queries, cases):
        jobs[path] = path.name, dict(queries=queries, cases=cases)

    expect(HERE / "limits/descent.attempt", ["living issue"], {
        "only great grandchild survives": [["living issue", p, "Li"] for p in ["David", "Ari", "Gad"]]})
    expect(HERE / "limits/liberty.attempt", ["has liberty"], {
        "only far end open": [["has liberty", p] for p in "ABC"], "none open": []})

    family = EXAMPLES / "inheritance.book"
    cases = metadata(HERE / "traditions/inheritance.json")["cases"]
    cases.update({
        "collateral search required": [["further inquiry", "David"]],
        "great grandchild defeats daughter": [["inherits", "David", "Li"]],
        "living ancestor blocks deeper claim": [["inherits", "David", "Gad"]],
        "inconsistent survival": [["check pedigree", "David"]]})
    queries = ["inherits", "check pedigree", "further inquiry"]
    expect(family, queries, cases)
    for name, fact in [("cycle", 'Yes "daughter" for "Li", "David"'),
                       ("classification", 'Yes "daughter" for "David", "Ari"'),
                       ("two fathers", 'Yes "father" for "David", "Ben"'),
                       ("own father", 'Yes "father" for "David", "David"')]:
        dest = tmp / (name + ".book")
        prefix = family.read_text().split('\n\nReading "', 1)[0]
        if name == "own father":
            prefix = prefix.replace('Yes "father" for "David", "Ezra"\n', '')
        dest.write_text(prefix + '\n' + fact + '\n\nReading "bad"\nYes "alive" for "Li"\n')
        expect(dest, queries, {"bad": [["check pedigree", "David"]]})

    cases = metadata(HERE / "pacific/impediments.json")["cases"]
    for label in ["three links between the parties", "reverse three links"]:
        cases[label] = [["impediment", "P"]]
    cases["circular parentage"] = [["check record", p] for p in "PQ"]
    expect(EXAMPLES / "impediments.book", ["impediment", "check record"], cases)
    shared = (EXAMPLES / "impediments.book").read_text().split('\n\nReading "', 1)[0]
    dest = tmp / "self.book"
    dest.write_text(shared.replace('"Ada", "Bea", "today"', '"Ada", "Ada", "today"')
                    + '\n\nReading "one party"\n')
    expect(dest, ["impediment", "check record"], {"one party": [["check record", "P"]]})
    pred = "subsidiary relationship"
    expect(EXAMPLES / "subsidiaries.book", [pred], {
        k: [[pred, x, y] for x, y in pairs.split()] for k, pairs in [
            ("three different grounds", "AB AC AD BC BD CD"),
            ("missing middle link", "AB CD"),
            ("two paths to D", "AB AC AD BD CD")]})

    # Check a longer chain than the three-node exhaustive test, with edges in reverse order.
    nodes = "ABCDEFGHIJK"
    src = (EXAMPLES / "subsidiaries.book").read_text().replace(
        '"A", "B", "C", "D"', ", ".join(f'"{c}"' for c in nodes))
    links = [("majority voting rights", x, y) for x, y in zip(nodes, nodes[1:])]
    dest = tmp / "chain.book"
    dest.write_text(readings(src, {"ten links": (links[::-1], [])}))
    expect(dest, [pred], {"ten links": [[pred, a, b] for a in nodes for b in nodes if a < b]})

    # Check absence only after saturation and use a fresh name for the private premise.
    src = (HERE / "limits/liberty.attempt").read_text()
    dest = tmp / "links.book"
    src = src.replace("\n\nEvidence\n", '''
  "missing" for "stone"
    under "No path" if not "has liberty"

Evidence
''')
    # Reuse a plausible internal name as real evidence. An alias must be fresh.
    src = src.replace("touches empty point", "induction 0")
    dest.write_text(src)
    expect(dest, ["has liberty", "missing"], {
        "only far end open": [["has liberty", p] for p in "ABC"],
        "none open": [["missing", p] for p in "ABC"]})
    check(jobs)


def graphs(tmp):
    # Exhaust all 512 directed graphs on three nodes including self-loops.
    # The independent oracle tests walks of length 1..3 by enumeration.
    nodes = "ABC"
    edges = list(product(nodes, repeat=2))
    cases = {}
    for i, graph in enumerate(subsets(edges)):
        hits = []
        for x, y in edges:
            if ((x, y) in graph or any((x, z) in graph and (z, y) in graph for z in nodes)
                    or any((x, z) in graph and (z, w) in graph and (w, y) in graph for z, w in edges)):
                hits.append(["controls", x, y])
                if x != y:
                    hits.append(["subsidiary relationship", x, y])
        cases[f"graph {i}"] = ([("majority voting rights", *e) for e in sorted(graph)], hits)
    src = (EXAMPLES / "subsidiaries.book").read_text().replace('"C", "D"\nComplete', '"C"\nComplete')
    dest = tmp / "graphs.book"
    dest.write_text(readings(src, cases))
    check({dest: ("directed graphs", dict(queries=["controls", "subsidiary relationship"],
                                         cases={k: v for k, (_, v) in cases.items()}))})


def guards(tmp):
    src = (HERE / "limits/descent.attempt").read_text()
    step = '"living issue" using "child" as "ancestor"'
    mandate = (EXAMPLES / "mandate.book").read_text()
    tests = [
        (src.replace(step, 'not ' + step), "negative self-reference"),
        (src.replace(step, step + ' and ' + step), "multiple recursive calls"),
        (src.replace('    under "One generation" if "parent of" using "descendant" as "child" and "survives"\n', ''),
         "nonrecursive base"),
        (src.replace(step, '"later"').replace('\n\nEvidence', '''
  "later" for "child", "descendant"
    under "Circular" if "living issue" using "child" as "ancestor"

Evidence'''), 'unknown or unavailable "later"'),
        (src.replace('Complete "parent of"\n', ''), 'no finding for "parent of"'),
        (src.replace(step, step + ' using "child" as "descendant"'), 'unbound result role'),
        (src.replace('"child" from "people"', '"child" from "other"'), 'another sort'),
        (mandate.replace('    under "Office policy" if "effective"',
                         '    under "Office policy" if "effective"\n    under "Loop" if "may sign"'),
         'induction requires unconditional coverage'),
        # The base supplies neither role positively. A self-call cannot
        # launder this into positive evidence for a projected witness.
        (src.replace('if "parent of" using "descendant" as "child" and "survives"',
                     'if "ancestor" equals "descendant"').replace('\n\nEvidence', '''
  "has issue" for "ancestor"
    under "Hidden" for some "descendant" if "living issue"

Evidence'''), 'needs a singleton domain')]
    paths = []
    for i, (text, _) in enumerate(tests):
        path = tmp / f"guard{i}.book"
        path.write_text(text)
        paths.append(path)
    for (_, reason), run in zip(tests, execute(paths), strict=True):
        stage = "execution" if reason.startswith("no finding") else "build"
        require(run.get("stage") == stage and reason in run.get("error", ""),
                f"expected {reason}, got {str(run)[:240]}")
    print(f"{len(tests)} unsafe uses rejected at the expected stage")


def quick(tmp):
    examples(tmp)
    guards(tmp)


if __name__ == "__main__":
    suites = dict(quick=quick, grid=grid, graphs=graphs, corpus=corpus)
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("suite", choices=suites)
    args = parser.parse_args()
    verify(HERE / "corpus.sha256")
    with TemporaryDirectory() as tmp:
        suites[args.suite](Path(tmp))
