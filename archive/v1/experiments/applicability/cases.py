"""Check the scope of four live books against the original cases and boundary inputs."""
from itertools import product
from pathlib import Path
import sys
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "experiments/induction"))
from regression import EXAMPLES, HERE, append, challenge_sets, check, metadata, readings, require, subsets, verify

LIVE = EXAMPLES / "applicability"
BOOKS = {
    "finder": ("emea/es-finding", "review find"),
    "adoption": ("emea/ug-adoption", "review age"),
    "election": ("traditions/election", "review electorate"),
    "recount": ("pacific/recount", "review district"),
}
RESTORE = "[must →] restore"
DEPOSIT = "[must →] deposit immediately"
VIEWS = "[must →] consider views of"
CONSENT = "[must →] obtain consent of"
REQUEST = "[must →] request recount"


def original(name, unit):
    cases = metadata(HERE / (unit + ".json"))
    cases, source = append(cases, (HERE / (unit + ".book")).read_text(), challenge_sets().get(unit, []))
    live = (LIVE / (name + ".book")).read_text()
    rules = live.split("\n\nEvidence\n")[0]
    evidence = source.split("\n\nEvidence\n")[1]
    if name == "recount":
        # The old book assumed these facts in prose. Keep the original gaps and dates.
        base = live.split("\n\nEvidence\n")[1].split('\n\nReading "')[0]
        blocks = evidence.split('\n\nReading "')[1:]
        totals = '\nYes "votes cast" for "East", "10000"\nYes "votes cast" for "West", "10000"'
        evidence = base
        for row in blocks:
            header, rest = row.split("\n", 1)
            evidence += '\n\nReading "' + header + totals + '\n' + rest.rstrip()
        evidence += '\n'
    return rules + "\n\nEvidence\n" + evidence, cases


def finder():
    for places, known, treasure in product(subsets(["Cadiz", "Leon"]),
                                            subsets(["Inez", "Ciro", "Rui"]), [False, True]):
        facts = [("found", "Inez", "Case", "Leon")]
        expected = [[DEPOSIT, "Inez", "Rui", "Case"]]
        facts += [("found", "Inez", "Bag", town) for town in sorted(places)]
        facts += [("known prior possessor", "Inez", "Bag", who) for who in sorted(known)]
        if treasure:
            facts.append(("treasure", "Bag"))
        if places and not treasure:
            if len(places) > 1 or len(known) > 1 or "Inez" in known:
                expected.append(["review find", "Inez", "Bag"])
            elif known:
                expected.append([RESTORE, "Inez", next(iter(known)), "Bag"])
            else:
                expected.append([DEPOSIT, "Inez", "Rui" if "Leon" in places else "Luz", "Bag"])
        yield facts, expected


def adoption():
    for ages, understands, impossible in product(subsets([13, 14, 15]), [False, True], [False, True]):
        facts = [("age", "Ara", str(n)) for n in sorted(ages)]
        expected = []
        if understands:
            facts.append(("court finds understanding", "File", "Ara"))
            expected.append([VIEWS, "Bench", "Ara", "File"])
        if impossible:
            facts.append(("expression impossible", "Ara"))
        if len(ages) != 1:
            expected.append(["review age", "File", "Ara"])
        elif min(ages) >= 14 and not impossible:
            expected.append([CONSENT, "Bench", "Ara", "File"])
        yield facts, expected


def election():
    # Vary the small college while keeping the large one and the whole people domain fixed.
    for roster in subsets(["Ann", "Bea", "Cal", "Dan", "Eve", "Fin"]):
        facts = [("member", who, "small") for who in sorted(roster)]
        facts += [("called", who, "small") for who in ["Cal", "Dan", "Eve", "Fin"]]
        expected = [["review electorate", "large"]]
        if len(roster) != 3:
            expected.append(["review electorate", "small"])
        elif {"Ann", "Bea"} <= roster:
            expected.append(["null by law", "small"])
        yield facts, expected


def recount():
    for totals, gaps in product(subsets([0, 8, 6000, 10000]), subsets([0, 8, 10, 12])):
        facts = [("votes cast", "West", "10000"), ("vote gap", "West", "Max", "Lee", "10"),
                 ("vote gap", "East", "Lee", "Lee", "0"), ("request made", "RO", "Judge", "East", "four")]
        facts += [("votes cast", "East", str(n)) for n in sorted(totals)]
        facts += [("vote gap", "East", "Lee", "Max", str(n)) for n in sorted(gaps)]
        expected = []
        if len(totals) != 1 or len(gaps) != 1 or not min(totals) or min(gaps) > min(totals):
            expected.append(["review district", "East"])
        elif min(gaps) <= (min(totals) - 1) // 1000:
            expected.extend([[REQUEST, "RO", "Judge", "East"], ["timely request", "RO", "Judge", "East", "four"]])
        yield facts, expected


def examples(tmp, jobs):
    # Run the untouched rule sections on the larger records to retain the
    # counterexamples. Remove columns that did not exist in the recount book.
    for name, (unit, review) in BOOKS.items():
        live = LIVE / (name + ".book")
        evidence = live.read_text().split("\n\nEvidence\n")[1]
        if name == "recount":
            evidence = "\n".join(line for line in evidence.splitlines()
                                 if not line.startswith(('Complete "candidate"', 'Yes "candidate"',
                                                         'Complete "votes cast"', 'Yes "votes cast"'))) + "\n"
        old = tmp / (name + "-original.book")
        original_rules = (HERE / (unit + ".book")).read_text().split("\n\nEvidence\n")[0]
        old.write_text(original_rules + "\n\nEvidence\n" + evidence)
        prior, current = expected[name]
        queries = metadata(HERE / (unit + ".json"))["queries"]
        jobs[old] = name + " original rules", dict(queries=queries, cases=prior)
        jobs[live] = name + " revised rules", dict(queries=queries + [review], cases=current)


# These are observations of the old rules beyond their stated scope, followed
# by the expected decisions under the new explicit applicability conditions.
return_bag = [RESTORE, "Inez", "Ciro", "Bag"]
deposit_case = [DEPOSIT, "Inez", "Rui", "Case"]
check_bag = ["review find", "Inez", "Bag"]
check_age = ["review age", "File", "Ara"]
views = [VIEWS, "Bench", "Ara", "File"]
consent = [CONSENT, "Bench", "Ara", "File"]
west = [REQUEST, "RO", "Judge", "West"]
timely = ["timely request", "RO", "Judge", "West", "four"]
expected = {
    "finder": ({
        "finder named as previous possessor beside an ordinary find":
            [[RESTORE, "Inez", "Inez", "Bag"], deposit_case],
        "competing possessors": [return_bag, [RESTORE, "Inez", "Luz", "Bag"]],
        "one possessor": [return_bag],
        "two locations": [[DEPOSIT, "Inez", p, "Bag"] for p in ["Luz", "Rui"]]}, {
        "finder named as previous possessor beside an ordinary find": [check_bag, deposit_case],
        "competing possessors": [check_bag],
        "one possessor": [return_bag],
        "two locations": [check_bag]}),
    "adoption": ({
        "missing age with a finding": [views],
        "inconsistent ages": [],
        "other child has two records": [consent]}, {
        "missing age with a finding": [views, check_age],
        "inconsistent ages": [check_age],
        "other child has two records": [consent]}),
    "election": ({
        "two omissions in each college": [["null by law", k] for k in ["small", "large"]],
        "timely petitions in both colleges": [["[must] rescind", "Bishop", k] for k in ["small", "large"]]}, {
        "two omissions in each college": [["null by law", "small"], ["review electorate", "large"]],
        "timely petitions in both colleges": [["[must] rescind", "Bishop", "small"], ["review electorate", "large"]]}),
    "recount": ({
        "same margin at two turnout levels": [[REQUEST, "RO", "Judge", "East"], west, timely],
        "missing and contradictory margins": [west]}, {
        "same margin at two turnout levels": [west, timely],
        "missing and contradictory margins": [["review district", "East"], ["review district", "West"]]})
}


def main(tmp):
    verify(HERE / "corpus.sha256")
    jobs = {}
    for name, (unit, review) in BOOKS.items():
        target = tmp / (name + ".book")
        src, spec = original(name, unit)
        target.write_text(src)
        jobs[target] = unit, dict(spec, queries=spec["queries"] + [review])
    require(sum(len(s["cases"]) for _, s in jobs.values()) == 34, "changed source cases")
    for generate, n in [(finder, 64), (adoption, 32), (election, 64), (recount, 256)]:
        name = generate.__name__
        src = (LIVE / (name + ".book")).read_text()
        if name == "election":
            src = src.replace('fixed "member"', 'varying "member"')
            src = "\n".join(line for line in src.splitlines()
                            if not (line.startswith('Yes "member"') and line.endswith('"small"')))
        grid = {f"case {i}": row for i, row in enumerate(generate())}
        require(len(grid) == n, "incomplete grid")
        path = tmp / (name + "-grid.book")
        path.write_text(readings(src, grid))
        queries = jobs[tmp / (name + ".book")][1]["queries"]
        jobs[path] = name + " boundaries", dict(queries=queries, cases={k: v for k, (_, v) in grid.items()})
    examples(tmp, jobs)
    check(jobs)


if __name__ == "__main__":
    with TemporaryDirectory() as tmp:
        main(Path(tmp))
