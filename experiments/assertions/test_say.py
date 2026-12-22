#!/usr/bin/env python3
"""Try to make two different rules produce the same words."""
import copy, sys
from pathlib import Path
import say

BOOKS = ('freeze', 'takings', 'castling')

def edits(x, sorts, scope):
    """Every tree one edit away. Swap a connective, a limit, the polarity
    of a test or two people, things or times that could change places."""
    op = x[0] if x else None
    if op in ('and', 'or'):
        yield [{'and': 'or', 'or': 'and'}[op], *x[1:]]
        for i in (1, 2):
            for y in edits(x[i], sorts, scope): yield [*x[:i], y, *x[i + 1:]]
    elif op == 'some':
        for y in edits(x[3], sorts, scope | {x[1]: x[2]}): yield [*x[:3], y]
    elif op == 'not':
        yield x[1]
        for y in edits(x[1], sorts, scope):
            if y[0] != 'not': yield ['not', y]
    elif op == 'compare':
        for other in '≥≤': 
            if other != x[1]: yield [op, other, *x[2:]]
        if x[2][0] == 'count':
            for y in edits(x[2][3], sorts, scope | {x[2][1]: x[2][2]}): yield [op, x[1], [*x[2][:3], y], x[3]]
    elif op == 'equal': yield ['not', x]
    elif op == 'call':
        yield ['not', x]
        args = x[2]
        for i in range(len(args)):
            for name, sort in scope.items():
                if args[i][0] == 'role' and sort == sorts[x[1]][i] and args[i][1] != name:
                    yield [op, x[1], [*args[:i], ['role', name], *args[i + 1:]]]

def flat(x):
    """The text shows one list for (a and b) and c, so compare modulo grouping."""
    if not isinstance(x, list) or not x: return x
    if x[0] in ('and', 'or'):
        parts = []
        for y in x[1:]:
            y = flat(y)
            parts += y[1:] if y[0] == x[0] else [y]
        return [x[0], *parts]
    return [flat(y) for y in x]

def plain(text): return ' '.join(text.split())

def main():
    total = 0
    for name in BOOKS:
        assert not [m for m in say.contract(say.load(say.HERE / f'{name}.law')) if m[0] != 'wartime'], name
        for language in ('en', 'he'):
            book, speaker = say.read(name, language)
            sorts = {d['name']: [s for _, s in d['roles']] for d in book['inputs'] + book['relations']}
            for rule in book['relations']:
                seen = {plain(speaker.provision(rule)): flat([[c['witnesses'], c['body']] for c in rule['clauses']])}
                for i, c in enumerate(rule['clauses']):
                    scope = dict(rule['roles']) | dict(c['witnesses'])
                    for body in edits(c['body'], sorts, scope):
                        other = copy.deepcopy(rule); other['clauses'][i]['body'] = body
                        tree = flat([[c['witnesses'], c['body']] for c in other['clauses']])
                        text = plain(speaker.provision(other))
                        assert seen.setdefault(text, tree) == tree, f'{name} {language} {rule["name"]}\n{text}\n{tree}\n{seen[text]}'
                        total += 1
    print(f'{total} edited rules, no two with the same words')
    # The kind alone decides whether an update is forbidden or required.
    book, speaker = say.read('freeze', 'en')
    freeze = next(r for r in book['relations'] if r['name'] == 'frozen')
    openings = []
    for kind in ('Prohibition', 'Obligation', 'Permission'):
        speaker.kinds['frozen'] = kind
        openings.append(speaker.provision(freeze).split(' on the day')[0])
    print(' / '.join(openings))
    assert len(set(openings)) == 3
    # A participant the words forget must stop the sentence.
    speaker.words['predicates']['linked']['en']['rest'] = 'to something'
    try: speaker.provision(next(r for r in book['relations'] if r['name'] == 'linked'))
    except say.Unsaid as e: print('declined:', e)
    else: raise AssertionError('a role disappeared')

if __name__ == '__main__': main()
