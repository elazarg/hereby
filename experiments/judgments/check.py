"""Compare the experiment with independent finite checks and the repository books."""
from itertools import combinations, product
from pathlib import Path

from questions import agendas, conflict, distinguish, experiments, table
from wallet import PANEL, PERSON, QUESTION, TALLY, trial

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]


def check_tree(cases, expected):
    groups, fixed, depth, tree = distinguish(cases)
    assert (len(groups), len(fixed), depth) == expected
    longest = 0
    for row, names in groups.items():
        node = tree
        taken = 0
        while isinstance(node, tuple):
            i, no, yes = node
            node = yes if row[i] else no
            taken += 1
        assert node == names
        longest = max(longest, taken)
    assert longest == depth
    assert len({tuple(r[i] for i in fixed) for r in groups}) == len(groups)


def small_tables():
    universe = list(product((False, True), repeat=3))
    pairs = list(combinations(range(3), 2))
    for mask in range(1, 256):
        rows = [r for j, r in enumerate(universe) if mask & (1 << j)]
        # Complete every proposed row allowed by its three pair projections.
        def pairwise(r):
            return all(any((s[i], s[j]) == (r[i], r[j]) for s in rows) for i, j in pairs)

        holes = [r for r in universe if r not in rows and pairwise(r)]
        example = conflict(rows)
        assert bool(holes) == bool(example)
        if example:
            votes, result, core = example
            assert result in holes and len(core) == 3
            assert all(sum(r[i] == result[i] for r in votes) >= 2 for i in range(3))

        # At depth two a first test must leave at most two distinct rows on
        # either branch. Any two different rows can then be separated.
        n = len(rows)
        depth = 0 if n == 1 else 1 if n == 2 else 2 if any(
            max(c.count(True), c.count(False)) <= 2 for c in zip(*rows)) else 3
        size = 0 if n == 1 else 1 if n == 2 else 2 if any(
            len({(r[i], r[j]) for r in rows}) == n for i, j in pairs) else 3
        cases = [({}, dict(enumerate(col))) for col in zip(*rows)]
        check_tree(cases, (n, size, depth))
    print("All 255 nonempty three-question tables agree on conflicts and interview sizes.")


def wallet():
    source = ROOT / "examples/parts/lost.parts"
    book = HERE / "wallet.parts"
    duty = "finder_duty(לוי,ארנק)"
    act = "qualifying_act(לוי,ארנק)"
    unmet = QUESTION
    agenda = [duty, act, unmet]
    observed = list(agendas(source, agenda, False))
    assert len(observed) == 2
    for facts, rows in observed:
        example = conflict(rows)
        assert bool(example) == (facts == "joint=1")
        if example:
            assert example[1:] == ((True, False, False), [0, 1, 2])
    check_tree(experiments(source, unmet, [])[0], (2, 1, 1))

    cases, skipped = trial(False)
    assert (len(cases), skipped) == (12, 4)
    for facts, col in cases:
        handed = {who for who in "RS" if facts["return" + who]}
        presumed = {who for who in "RS" if facts["presume" + who]}
        assert col[PERSON] == (len(handed | presumed) < 2)
        assert col[TALLY] == (len(handed) + len(presumed) < 2)
        assert (col[PERSON] != col[TALLY]) == (handed == presumed and len(handed) == 1)
        assert col[PANEL] == col[TALLY]
        for profile, answer in col.items():
            if isinstance(profile, str):
                continue
            rule = dict(profile)
            need_return = 1 if rule["return"] == "one" else 2
            need_presumed = 1 if rule["presumption"] == "one" else 2
            assert answer == (len(handed) < need_return and len(presumed) < need_presumed)
    check_tree(experiments(book, unmet, [])[0], (4, 2, 2))
    check_tree(experiments(book, unmet, [PERSON])[0], (5, 3, 3))
    check_tree(experiments(book, unmet, [PERSON, TALLY])[0], (6, 4, 3))
    check_tree(cases, (6, 4, 3))
    larger, excluded = trial(True)
    assert (len(larger), excluded) == (12, 4)
    for facts, col in larger:
        returns = int(facts["returnR"]) + int(facts["returnS"])
        presumptions = int(facts["presumeR"]) + int(facts["presumeS"])
        assert col[PERSON] and col[TALLY] == (returns + presumptions < 3)
        assert col[PANEL] == (returns == 0 or presumptions == 0)
        assert (col[PANEL] != col[TALLY]) == (returns == presumptions == 1)
    check_tree(larger, (6, 4, 3))
    check_tree(cases + larger, (7, 5, 3))
    assert sum(conflict(rows) is not None for _, rows in agendas(book, agenda, False)) == 4
    try:
        experiments(book, unmet, [act])
    except ValueError as e:
        assert "depends on the profile" in str(e)
    else:
        raise AssertionError("a varying reading was accepted as an independent control")
    print("Wallet · 24 cases, 7 patterns, 5 fixed questions or 3 with follow-up.")


def others():
    overtime = ROOT / "examples/parts/readings.parts"
    check_tree(experiments(overtime, "exempt(driver)", [])[0], (2, 1, 1))
    check_tree(experiments(overtime, "protected(driver)", [])[0], (1, 0, 0))
    plans = ["vote.passed(East)", "vote.passed(West)"]
    for book in ("pair", "pair-half"):
        path = ROOT / f"examples/decision/{book}.parts"
        questions = [*plans, "approval()"]
        assert sum(bool(r) for _, r, _ in table(path, questions, records=True)) == 27
        assert conflict(next(agendas(path, plans, True))[1]) is None
        assert conflict(next(agendas(path, questions, True))[1])[1] == (False, False, True)
    delivery = [f"deliver({depot})" for depot in ("North", "East", "West")]
    rows = next(agendas(ROOT / "books/dispatch.law", delivery, True))[1]
    assert conflict(rows)[1] == (False, False, False)
    print("Overtime, two trust editions and dispatch agree with independent predictions.")


if __name__ == "__main__":
    small_tables()
    wallet()
    others()
