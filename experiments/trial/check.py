"""Replay from the repo root with python3 experiments/trial/check.py."""
from itertools import product
import events
import rules
from partition import refine

values = (False, True, None)
cases = list(product(('buyer', 'seller'), values, (False, True), values))
cases = [c for c in cases if c[2] or c[3] is False]


def expected(actor, reasonable, change, unjust):
    # Explicit independent obstacle choices. Each inner tuple gives alternatives.
    options = {
        'actor': (actor != 'buyer',),
        'reasonable': {True: (False,), False: (True,), None: (True, False)}[reasonable],
        'reliance': (False, True) if unjust is None else (change and unjust,),
    }
    after = frozenset(frozenset(k for k, b in zip(options, bits) if b)
                      for bits in product(*options.values()))
    return frozenset(s | {'receipt'} for s in after), after


def verdict(report):
    return tuple(frozenset(not obstacles for obstacles in instant) for instant in report)


if __name__ == '__main__':
    assert len(cases) == 24
    for case in cases:
        for model in (events, rules):
            actual = model.solve(*case)
            assert actual == expected(*case), (model, case, actual, expected(*case))
    print(f'{len(cases)} cases × 2 instants agree across both engines and the brief')
    old, new, splits = refine(cases, lambda c: verdict(expected(*c)), lambda c: expected(*c))
    print(f'{old} verdict profiles, {new} obstacle profiles, {len(splits)} split verdicts')
