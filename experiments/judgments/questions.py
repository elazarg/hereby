"""Two finite questions about the answers returned by a lawbook.

panel holds the case fixed and varies the questions.
design holds the question fixed and varies the case.
"""
import argparse
from functools import cache
from itertools import combinations, product
import json
from pathlib import Path
import subprocess

LAW = Path(__file__).resolve().parents[2] / ".lake/build/bin/law"


def at(tree, facts):
    while isinstance(tree, dict):
        tree = tree["yes" if facts[tree["finding"]] else "no"]
    if type(tree) is not bool:
        raise ValueError("expected a Boolean reading")
    return tree


def table(book, questions, *, records=False):
    """Align by issue and finding identity, allowing different local supports."""
    reports = []
    names = set()
    for question in questions:
        args = (["ask", book, question, "--full-json"] if records else
                ["readings", book, "--on", question, "--json"])
        result = subprocess.run([LAW, *args], text=True, stdout=subprocess.PIPE, check=True)
        report = json.loads(result.stdout)
        if records:
            report = {"fixed": report["parameters"], "outcomes": [
                {"profile": [], "domain": report["domain"], "yes": report["condition"]}]}
        for key in report["fixed"]:
            if set(key) != {"finding"}:
                raise ValueError(f"this experiment supports named findings only, got {key}")
            names.add(key["finding"])
        rows = {}
        for outcome in report["outcomes"]:
            profile = tuple(sorted(map(tuple, outcome["profile"])))
            if profile in rows:
                raise ValueError("duplicate profile")
            rows[profile] = outcome
        if reports and rows.keys() != reports[0].keys():
            raise ValueError("questions have different profiles")
        reports.append(rows)

    names = sorted(names)
    # Do not silently exceed the reference budget when combining questions.
    if (1 << len(names)) * len(reports[0]) > 65536:
        raise ValueError("combined table exceeds 65,536 settings")
    for bits in product((False, True), repeat=len(names)):
        facts = dict(zip(names, bits))
        answers = {}
        for profile in reports[0]:
            rows = [report[profile] for report in reports]
            admitted = at(rows[0]["domain"], facts)
            if any(at(row["domain"], facts) != admitted for row in rows[1:]):
                raise ValueError("questions disagree on admission")
            if admitted:
                answers[profile] = tuple(at(row["yes"], facts) for row in rows)
        yield facts, answers, len(reports[0])


def conflict(rows):
    """Find a majority outside the possible rows and shrink its inconsistent claims."""
    # Three votes with a repeated answer vector always give that vector.
    rows = dict.fromkeys(rows)
    for votes in combinations(rows, 3):
        result = tuple(sum(column) >= 2 for column in zip(*votes))
        if result in rows:
            continue
        core = list(range(len(result)))
        for i in range(len(result)):
            trial = [j for j in core if j != i]
            if not any(all(r[j] == result[j] for j in trial) for r in rows):
                core = trial
        return votes, result, core
    return None


def label(profile):
    if isinstance(profile, str):
        return f"control {profile}"
    return ", ".join(f"{issue}={choice}" for issue, choice in profile)


def case_name(facts):
    return ", ".join(f"{k}={int(v)}" for k, v in facts.items()) or "(no varying facts)"


def answers(row):
    return " ".join("yes" if bit else "no" for bit in row)


def agendas(book, questions, records):
    if records:
        # One representative record per answer vector. Repeating an answer
        # in a panel of three cannot produce an inconsistent majority.
        examples = {}
        for facts, row, _ in table(book, questions, records=True):
            if row:
                examples.setdefault(row[()], case_name(facts))
        yield "all admitted records", examples
    else:
        for facts, profiles, _ in table(book, questions):
            examples = {}
            for profile, row in profiles.items():
                examples.setdefault(row, label(profile))
            if examples:
                yield case_name(facts), examples


def panel(book, questions, records):
    total = bad = 0
    for scope, rows in agendas(book, questions, records):
        if not rows:
            continue
        total += 1
        example = conflict(rows)
        if example:
            bad += 1
            if bad == 1:
                votes, result, core = example
                print("First failure at", scope)
                for vote in votes:
                    print(" ", rows[vote], answers(vote))
                print("  Majority", answers(result))
                print("  One inclusion-minimal conflict")
                for i in core:
                    print("   ", questions[i], "yes" if result[i] else "no")
    if not total:
        raise ValueError("no admitted cases")
    if records:
        print("An inconsistent majority is possible." if bad else "All majorities extend.")
    else:
        print(f"{bad} of {total} admitted settings allow an inconsistent majority.")


def experiments(book, question, controls):
    """Build one column per case that every profile admits."""
    cases = []
    skipped = 0
    for facts, rows, count in table(book, [question, *controls]):
        if len(rows) != count:
            skipped += 1
            continue
        column = {p: row[0] for p, row in rows.items()}
        for i, control in enumerate(controls, 1):
            values = {r[i] for r in rows.values()}
            if len(values) != 1:
                raise ValueError(f"{control} depends on the profile")
            column[control] = values.pop()
        cases.append((facts, column))
    if not cases:
        raise ValueError("no common cases for this comparison")
    return cases, skipped


def distinguish(cases):
    """Exact small-instance search with unit cost per binary answer."""
    # Equal rows are indistinguishable on this entire menu.
    if not cases or not cases[0][1]:
        raise ValueError("an interview needs at least one case and one candidate")
    if any(col.keys() != cases[0][1].keys() for _, col in cases):
        raise ValueError("different candidates across cases")
    groups = {}
    for name in cases[0][1]:
        row = tuple(col[name] for _, col in cases)
        groups.setdefault(row, []).append(name)
    rows = list(groups)
    # Two columns making the same split are interchangeable for this cost.
    splits = {}
    for i, column in enumerate(zip(*rows)):
        if len(set(column)) > 1:
            splits.setdefault(tuple(x != column[0] for x in column), i)
    indices = list(splits.values())

    def separates(test):
        return len({tuple(r[i] for i in test) for r in rows}) == len(rows)

    # Each useful question splits at least one remaining class.
    fixed = next(test for n in range(len(rows)) for test in combinations(indices, n)
                 if separates(test))

    @cache
    def choose(block):
        if len(block) == 1:
            return 0, groups[rows[block[0]]]
        best = None
        for i in indices:
            no = tuple(k for k in block if not rows[k][i])
            yes = tuple(k for k in block if rows[k][i])
            if no and yes:
                left, right = choose(no), choose(yes)
                depth = 1 + max(left[0], right[0])
                if best is None or depth < best[0]:
                    best = depth, (i, left[1], right[1])
        return best

    depth, tree = choose(tuple(range(len(rows))))
    return groups, fixed, depth, tree


def show_design(cases, skipped):
    groups, fixed, depth, tree = distinguish(cases)
    print(f"{len(cases)} common cases, {skipped} excluded settings, {len(groups)} answer patterns.")
    print(f"Shortest fixed list ({len(fixed)})")
    for i in fixed:
        print(" ", case_name(cases[i][0]))
    for row, group in groups.items():
        print(" ", answers(row[i] for i in fixed), " → ", " / ".join(map(label, group)))

    def show(node, prefix):
        if isinstance(node, list):
            print(prefix + " / ".join(map(label, node)))
            return
        i, no, yes = node
        print(prefix + case_name(cases[i][0]))
        indent = " " * len(prefix)
        show(no, indent + "  no  → ")
        show(yes, indent + "  yes → ")

    print(f"Adaptive interview (worst case {depth})")
    show(tree, "  ")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    audit = commands.add_parser("panel")
    audit.add_argument("--records", action="store_true",
                       help="allow disagreement on the underlying record")
    audit.add_argument("book")
    audit.add_argument("questions", nargs="+")
    test = commands.add_parser("design")
    test.add_argument("book")
    test.add_argument("question")
    test.add_argument("--control", action="append", default=[])
    args = parser.parse_args()
    try:
        if args.command == "panel":
            panel(args.book, args.questions, args.records)
        else:
            show_design(*experiments(args.book, args.question, args.control))
    except subprocess.CalledProcessError as error:
        parser.error(f"law exited with status {error.returncode}")
    except ValueError as error:
        parser.error(str(error))
