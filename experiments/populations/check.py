"""Independent finite oracles for the roster search, plus source and scope controls."""
from itertools import combinations, product
import json
from pathlib import Path
from subprocess import run
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
LAW = ROOT / ".lake/build/bin/law"


def invoke(*args, code=0):
    result = run(args, cwd=ROOT, text=True, capture_output=True, timeout=90)
    if result.returncode != code:
        raise AssertionError((args, result.returncode, result.stdout[:500], result.stderr[:500]))
    return result.stdout if code == 0 else result.stderr


def search(book, left, right, *menu):
    report = json.loads(invoke(HERE / "run.sh", book, left, right, *menu, "--json"))
    assert (report["left"], report["right"]) == (left, right)
    trials = report["trials"]
    assert len(trials) == 2 ** len(menu)
    assert trials == sorted(trials, key=lambda t: len(t["additions"]))
    return trials


def counts(group, expected, disagreements):
    assert group["settings"] == expected and group["differences"] == disagreements
    assert (group["witness"] is not None) == bool(disagreements)
    return group["witness"]


def trust():
    # A strictly winning coalition on each panel must use distinct
    # signers. Enumerate assignments of abstain/East/West independently.
    base = ["Ada", "Bo", "Cy"]
    extra = ["Dee", "Eli", "Fay"]
    trials = search(HERE / "trust.parts", "double_authorization()", "pooled_double()",
                    *(HERE / f"{x}.law" for x in extra))
    roster = [tuple(x for _, x in t["additions"]) for t in trials]
    assert set(roster) == {s for n in range(4) for s in combinations(extra, n)}
    for t, added in zip(trials, roster):
        people = base + list(added)
        east = set(people)
        west = east - {"Dee", "Eli"}
        separating = []
        for ballots in product(["abstain", "East", "West"], repeat=len(people)):
            signers = dict(zip(people, ballots))
            yes_east = sum(signers[v] == "East" for v in east)
            yes_west = sum(signers[v] == "West" for v in west)
            # Under the common electorate, double approval is impossible.
            if yes_east > len(east) // 2 and yes_west > len(west) // 2:
                separating.append({f"signs({v}, {b})" for v, b in signers.items() if b != "abstain"})
        count = len(separating)
        assert count == (3 if added == ("Dee", "Eli") else 0)
        assert t["lost"] == 0
        counts(t["gained"], 0, 0)
        witness = counts(t["retained"], 3 ** len(people), count)
        if witness:
            assert witness["before"] == [False, False] and witness["after"] == [True, False]
            assert {a for a in witness["positiveInputs"] if a.startswith("signs(")} in separating
    # Two of the three original trustees sign West. The remaining
    # original trustee and Dee each abstain or sign East.
    _, single = search(HERE / "trust.parts", "vote.passed(West)", "pool.passed(West)",
                       HERE / "Dee.law")
    counts(single["retained"], 81, 3 * 2 * 2)


def dispatch(folder):
    book = HERE / "dispatch.parts"
    addition = HERE / "Harbour.law"
    pair = ("deliver(West)", "inferred_west()")
    original, extended = search(book, *pair, addition)
    counts(original["retained"], 3, 0)
    counts(extended["retained"], 3, 0)
    assert extended["lost"] == 0
    w = counts(extended["gained"], 1, 1)
    assert w["before"] is None and w["after"] == [False, True]
    assert w["positiveInputs"] == ["called(Harbour)"]

    # Independently check that no other decoder can repair the problem.
    parts = folder / "larger.parts"
    parts.write_text(f"include {book}\nrecord {addition}\nextend Depot\n")
    args = ("western", "--from", "northern", "eastern")
    invoke(LAW, "preserve", book, *args)
    invoke(LAW, "preserve", parts, *args, code=2)

    # A quantified claim can change on every retained record even when
    # the new caller is absent in the actual record.
    _, scoped = search(book, "needed()", "always_listed()", addition)
    w = counts(scoped["retained"], 3, 3)
    assert w["before"] == [True, True] and w["after"] == [True, False]
    assert not dict(w["settings"])["?harbour"]
    counts(scoped["gained"], 1, 1)

    # A settled new call prevents every old setting from extending.
    fixed = folder / "fixed.law"
    fixed.write_text("type Depot = New\nyes called(New)\n")
    _, disjoint = search(book, *pair, fixed)
    assert disjoint["lost"] == 3 and sum(dict(disjoint["lostExample"]).values()) == 1
    counts(disjoint["retained"], 0, 0)
    counts(disjoint["gained"], 1, 1)

    # An impossible combination must invalidate the search even when
    # either singleton already exposes a genuine difference.
    other = folder / "other.law"
    other.write_text("type Depot = Other\nyes called(Other)\n")
    error = invoke(HERE / "run.sh", book, *pair, fixed, other, code=1)
    assert "no admissible world" in error


def roles(folder):
    book, extra = folder / "base.law", folder / "extra.law"
    book.write_text("""type Person = Ada
type Office = Bo
role Sender = Person
input sent(Sender,Office) closed
vary sent(Ada,Bo) = courier
define anyone()
  under "At least one sender" if some s:Sender (sent(s,@Bo))
define everyone()
  under "Every sender" if every s:Sender (sent(s,@Bo))
""")
    pair = ("anyone()", "everyone()")
    extra.write_text("type Person = Bo\nvary sent(Bo,Bo) = courier\n")
    assert "--share courier" in invoke(HERE / "run.sh", book, *pair, extra, code=1)
    _, shared = json.loads(invoke(HERE / "run.sh", book, *pair, extra, "--share", "courier",
                                   "--json"))["trials"]
    counts(shared["retained"], 2, 0)
    extra.write_text("type Person = Bo\nvary sent(Bo,Bo) = second\n")
    _, independent = search(book, *pair, extra)
    counts(independent["retained"], 4, 2)

    for change, error in [("no sent(Ada,Bo)", "does not concern the new Person"),
                          ("assume sent(Ada,Bo)", "only a type and evidence")]:
        extra.write_text("type Person = Bo\n" + change + "\n")
        assert error in invoke(HERE / "run.sh", book, *pair, extra, code=1)


if __name__ == "__main__":
    trust()
    with TemporaryDirectory() as name:
        dispatch(Path(name))
        roles(Path(name))
    print("Rosters · all eight trust panels, scoped dispatch, disjoint domains, shared findings and invalid additions.")
