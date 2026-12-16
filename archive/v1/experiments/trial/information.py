"""What information suffices to choose one follow-up action?"""
from itertools import combinations, product

import events
import rules
from scope import extend, replay, scopes, terms

empty, A, B, AB = scopes


def subsets(items):
    for n in range(len(items) + 1):
        for group in combinations(items, n):
            yield frozenset(group)


def partitions(items):
    if not items:
        yield ()
        return
    head, *tail = items
    for cells in partitions(tail):
        yield (frozenset([head]),) + cells
        for i, cell in enumerate(cells):
            yield cells[:i] + (cell | {head},) + cells[i+1:]


def case(receipts, move):
    initial = tuple(('buyer', name in receipts, True, frozenset(name)) for name in 'AB')
    follow = (('buyer', True, True, move),) if move else ()
    return initial + follow, empty


def table():
    keys = list(product(scopes, repeat=2))
    cases = [case(*key) for key in keys]
    reports = replay(cases)
    for key, facts, answer in zip(keys, cases, reports, strict=True):
        assert answer == key[0] | key[1]
        assert answer == extend(events, *facts) == extend(rules, *facts)
    return dict(zip(keys, reports))


def minimal(rows):
    return frozenset(r for r in rows if not any(other < r for other in rows))


def check(out):
    menus = list(subsets(scopes))
    profiles = []
    for worlds in subsets(scopes):
        if not worlds:
            continue
        for cells in partitions([w for w in scopes if w in worlds]):
            rows = [frozenset(m for m in scopes if all(out[w,m] == terms for w in cell))
                    for cell in cells]
            reduced = minimal(rows)
            wins = set()
            for menu in menus:
                # Enumerate actual policies independently of row reduction.
                possible = any(all(out[w,m] == terms for cell,m in zip(cells,policy)
                                   for w in cell)
                               for policy in product(menu, repeat=len(cells)))
                assert possible == all(menu & row for row in reduced)
                if possible:
                    wins.add(menu)
            profiles.append((reduced, wins))
    for (a, x), (b, y) in product(profiles, repeat=2):
        assert (x <= y) == all(any(r <= t for r in a) for t in b)
        assert (x == y) == (a == b)
    print(len(profiles), 'information structures ×', len(menus), 'menus,',
          len(profiles)**2, 'ordered comparisons,',
          len({p[0] for p in profiles}), 'distinct guarantee profiles')


def policies(out, worlds, signals, moves):
    if not worlds or any(not signals(w) for w in worlds):
        raise ValueError('a nonempty evidence set and possible replies are required')
    replies = sorted(set().union(*(signals(w) for w in worlds)))
    for choices in product(moves, repeat=len(replies)):
        p = dict(zip(replies, choices))
        if all(out[w,p[s]] == terms for w in worlds for s in signals(w)):
            yield p


if __name__ == '__main__':
    out = table()
    check(out)
    worlds = (A, B, AB)
    alternatives = (empty, AB)
    moves = (empty, A, B)
    silent = lambda w: ('?',)
    inspect = lambda w: ('yes' if 'A' in w else 'no',)
    incomplete = lambda w: inspect(w) + ('?',)
    margins = lambda ws: [{term in w for w in ws} for term in 'AB']
    assert margins(worlds) == margins(alternatives)
    assert not list(policies(out, worlds, silent, moves))
    assert list(policies(out, worlds, inspect, moves)) == [{'yes': B, 'no': A}]
    assert not list(policies(out, worlds, incomplete, moves))
    assert not list(policies(out, alternatives, inspect, moves))
    # A combined notice defeats uncertainty without any inspection.
    assert list(policies(out, worlds, silent, scopes)) == [{'?': AB}]
    print('One term per action. A received? yes → B, no → A. Silence defeats guarantee.')
