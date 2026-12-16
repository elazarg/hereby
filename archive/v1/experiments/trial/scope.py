"""Term-specific extension of both frozen routes, compared to a Law book."""
from hashlib import sha256
from itertools import product
from pathlib import Path
from subprocess import check_output
from tempfile import TemporaryDirectory

import events
import rules
from partition import refine

here = Path(__file__).resolve().parent
terms = frozenset("AB")
scopes = tuple(map(frozenset, ("", "A", "B", "AB")))
# Each notice has a sender, receipt status, reasonableness and set of terms.
notices = list(product(("buyer", "seller"), (True, False), (True, False), scopes))
good = ("buyer", True, True, terms)


def extend(model, history, barred):
    restored = set()
    for actor, received, reasonable, scope in history:
        for term in scope:
            blocked = term in barred
            report = model.solve(actor, reasonable, blocked, blocked)[int(received)]
            if frozenset() in report:
                restored.add(term)
    return frozenset(restored)


def remaining(model, history, barred):
    return (extend(model, history + (good,), barred)
            - extend(model, history, barred))


def scenarios():
    # Vary one notice freely, then vary both scopes with qualifying notices.
    for barred in scopes:
        for notice in notices:
            yield (notice,), barred
        for a, b in product(scopes, repeat=2):
            yield (good[:3] + (a,), good[:3] + (b,)), barred
        # No single witness has both receipt and reasonableness.
        yield (("buyer", False, True, terms), ("buyer", True, False, terms)), barred


def evidence(history, barred):
    for i, (actor, received, reasonable, scope) in enumerate(history):
        if actor == "buyer":
            yield f'Yes "buyer sent notice" for "{i}"'
        if received:
            yield f'Yes "seller received notice" for "{i}"'
        if reasonable:
            yield f'Yes "notification is reasonable" for "{i}"'
        for term in sorted(scope):
            yield f'Yes "notice demands strict performance of term" for "{i}", "{term}"'
    for term in sorted(barred):
        yield f'Yes "material change in reliance on waiver" for "{term}"'
        yield f'Yes "retraction unjust because of that change" for "{term}"'


def book(cases):
    source = (here / 'waiver.ruleset').read_text()
    yield source
    yield 'Evidence'
    yield 'Domain "terms" contains "A", "B"'
    yield 'Domain "notices" contains "0", "1", "2"'
    for line in source.splitlines():
        if line.strip().startswith(('fixed ', 'varying ')):
            yield 'Complete "' + line.split('"')[1] + '"'
    for term in sorted(terms):
        yield f'Yes "buyer waived an executory term" for "{term}"'
    for i, case in enumerate(cases):
        yield f'\nReading "{i}"'
        yield from evidence(*case)


def replay(cases):
    with TemporaryDirectory() as tmp:
        path = Path(tmp) / 'scope.book'
        path.write_text('\n'.join(book(cases)) + '\n')
        lines = check_output(['lake', 'env', 'lean', '--run', str(here / 'Replay.lean'),
                              str(path)], text=True).splitlines()
    assert len(lines) == len(cases)
    assert all(line.startswith('=') for line in lines)
    return [frozenset(line[1:]) for line in lines]


if __name__ == '__main__':
    digest = sha256((here / 'reserved.txt').read_bytes()).hexdigest()
    assert digest in (here / 'brief.md').read_text()
    cases = list(scenarios())
    future = [(history + (good,), barred) for history, barred in cases]
    lines = replay(cases + future)
    for i, (history, barred) in enumerate(cases):
        now, later = lines[i], lines[i + len(cases)]
        for model in (events, rules):
            result = extend(model, history, barred)
            assert result == now, (history, barred, result, now)
            assert remaining(model, history, barred) == later - result
            assert later == terms - barred
    print(len(cases), 'histories and their continuations agree with Law')
    for model in (events, rules):
        def current(c):
            return extend(model, *c)

        def power(c):
            return remaining(model, *c)

        print(model.__name__, 'current vs current + future', refine(cases, current, power)[:2])
        for scope in scopes[1:]:
            c = ((good[:3] + (scope,),), frozenset())
            assert current(c) == scope and power(c) == terms - scope
    # Unknown reasonableness of one notice covering both terms.
    for model in (events, rules):
        shared = {extend(model, (('buyer', True, r, terms),), frozenset())
                  for r in (False, True)}
        marginal = model.solve('buyer', None, False, False)[1]
        independent = {frozenset(t for t, obstacles in zip('AB', pair) if not obstacles)
                       for pair in product(marginal, repeat=2)}
        assert shared == {frozenset(), terms}
        assert independent - shared == {frozenset("A"), frozenset("B")}
        # Neither of two defective notices can borrow the other's good feature.
        split = (("buyer", False, True, terms), ("buyer", True, False, terms))
        assert not extend(model, split, frozenset())
        assert refine(cases, current, power)[:2] == (4, 9)
    print('Shared judgment gives 2 joint outcomes. Independent completion gives 4.')
