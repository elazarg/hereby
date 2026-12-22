#!/usr/bin/env python3
"""Compare each rewritten book with the book it came from, in every listed record."""
import itertools, re, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
LAW = ROOT / '.lake/build/bin/law'
NAME = r'[^\W\d][\w.]*'

def original(path):
    """Keep the original rules. Their inputs come from the bridge instead."""
    text = path.read_text(encoding='utf-8')
    names = set(re.findall(rf'^(?:define|input) ({NAME})', text, re.M))
    keep, rule = [], False
    for line in text.splitlines():
        rule = line.startswith('define') or rule and line.startswith('  ')
        if rule: keep.append(line)
    def rename(part):
        return part if part.startswith('"') else re.sub(
            rf'(?<![@\w.]){NAME}(?=\()', lambda m: 'was.' + m[0] if m[0] in names else m[0], part)
    # Labels in the chess book are unquoted and contain no calls.
    return '\n'.join(''.join(map(rename, re.split(r'("[^"]*")', l))) for l in keep)

def domains(text):
    return {m[1]: m[2].split(', ') for m in re.finditer(r'^type (\w+) = (.*)$', text, re.M)}

def record(text, facts):
    """Every cell is no unless listed. A label may govern several cells."""
    values, lines = domains(text), []
    for name, fields, mode in re.findall(r'^input (\w+)\((.*?)\) (open|closed)', text, re.M):
        sorts = [f.split(':')[1] for f in fields.split(', ') if f]
        for cell in itertools.product(*(values[s] for s in sorts)):
            hits = [v for (n, pattern), v in facts.items() if n == name and
                    all(p in ('*', c) for p, c in zip(pattern, cell))]
            call = f'{name}({",".join(cell)})'
            if hits and hits[0] is not True: lines.append(f'vary {call} = {hits[0]}')
            elif hits: lines.append(f'yes {call}')
            elif mode == 'open': lines.append(f'no {call}')
    return '\n'.join(lines)

def compare(book, facts, claims):
    new = (HERE / f'{book}.law').read_text(encoding='utf-8')
    source = ROOT / 'cases/chess-castling/rules.law' if book == 'castling' else HERE / f'before/{book}.law'
    count = itertools.count(1)
    bridge = re.sub(r'under "(.*?)"', lambda m: f'under "Bridge {next(count)} {m[1]}"',
                    (HERE / f'before/{book}.bridge').read_text(encoding='utf-8'))
    old = re.sub(r'under "?', lambda m: m[0] + 'Before ', original(source))
    parts = [new, old, bridge, record(new, facts)]
    contract = []
    for i, (head, ours, theirs) in enumerate(claims, 1):
        contract.append(f'define agree{i}({head})\n  under "Same answer {i}" if ({ours} and was.{theirs}) or (not {ours} and not was.{theirs})')
    port = lambda t: re.findall(rf'^define ((?:was\.)?{NAME})(\(.*?\))', t, re.M)
    heads = dict(port('\n'.join(parts)))
    calls = [re.findall(rf'{NAME}(?=\()', c) for _, a, b in claims for c in (a, 'was.' + b)]
    used = [n for n in dict.fromkeys(n for c in calls for n in c) if n in heads]
    contract = [f'define {n}{heads[n]}' for n in used] + contract
    with tempfile.TemporaryDirectory() as d:
        a, b = Path(d) / 'both.law', Path(d) / 'agree.contract'
        a.write_text('\n'.join(parts) + '\n', encoding='utf-8')
        cats = re.findall(rf'^category {NAME} = \w+$', new, re.M)
        b.write_text('\n'.join(contract + [c for c in cats if c.split()[1] in used]) + '\n', encoding='utf-8')
        r = subprocess.run([LAW, 'verify', a, b], capture_output=True, text=True, timeout=300)
    return r.returncode, r.stdout + r.stderr

SALARY = 'c:Component, p:Person, o:Office'
FREEZE = [
    (SALARY + ', d:Day', 'salary(c,p,o,d)', 'משכורת(p,c,o,d)'),
    ('o:Office, i:Index', 'linked(o,i)', 'מסלול(o,i)'),
    (SALARY + ', i:Index, d:Day', 'frozen(c,p,o,i,d)', 'הקפאה(p,c,o,d,i)'),
    (SALARY + ', i:Index, r:Day, d:Day', 'updated_from(c,p,o,i,r,d)', 'עדכון(p,c,o,d,i,r)'),
    ('n:Norm', 'yields(n)', 'כפופה(n)'),
    ('n:Norm, ' + SALARY + ', i:Index, d:Day', 'yields_to_freeze(n,c,p,o,i,d)', 'עדיפות_הקפאה(p,c,o,d,i,n)'),
    ('n:Norm, ' + SALARY + ', i:Index, r:Day, d:Day', 'yields_to_update(n,c,p,o,i,r,d)', 'עדיפות_עדכון(p,c,o,d,i,r,n)'),
    ('m:Minister', 'in_charge(m)', 'ממונה(m)')]
# One label per relation. Each answer reads its own tuple, so sharing a
# label across people and days still tries every combination it can see.
FREEZE_FACTS = {('holds', '***'): 'holding', ('earned', '****'): 'earning', ('in_money', '*'): 'money',
    ('statute', '*'): 'law', ('made_under', ('order', 'basic_law')): 'listed', ('made_under', ('order', 'outside')): 'unlisted'}
TAKINGS = [('', 'some g:Government (some p:Property (unlawful_taking(g,p)))', 'taking_violation()'),
           ('', 'some s:Soldier (some p:Property (unlawful_quartering(s,p)))', 'quartering_violation()')]
def two_takings():
    """Both are private and for public use. Vary what was taken and paid."""
    return {(n, c): True if n in ('privately_owned', 'public_use') else v for (n, c), v in property_facts('house', 'farm').items()}
def property_facts(*houses):
    facts = {('wartime', ()): 'war'}
    for h in houses:
        facts |= {('took', ('union', h)): 'took_' + h, ('privately_owned', (h,)): True,
                  ('public_use', (h, 'union')): 'use_' + h, ('compensated', ('union', h)): 'paid_' + h}
    h = houses[0]
    return facts | {('privately_owned', (h,)): 'private_' + h, ('quartered', ('Cy', h)): 'billeted', ('owns', ('Ada', h)): 'owner',
                    ('consented', ('Ada', 'Cy', h)): 'agreed', ('prescribed', ('Cy', h)): 'manner'}
CASTLING = [('w:Wing, t:Time', 'keeps_right(@White,w,t)', 'right(w,t)'),
            ('w:Wing, t:Time', 'prevented(@White,w,t)', 'prevented(w,t)'),
            ('w:Wing, t:Time', 'may_castle(@White,w,t)', 'may_castle(w,t)'),
            ('t:Time, u:Time', 'same(t,u)', 'same(t,u)'),
            ('t:Time', 'some p:Player (may_claim_draw(p,t))', 'claim(t)')]
BOARD = {('next', (str(i), str(i + 1))): True for i in range(1, 6)}
BOARD |= {('rook', ('kingside', 'rook_h')): True, ('rook', ('queenside', 'rook_a')): True,
          ('opponent', ('White', 'Black')): True, ('opponent', ('Black', 'White')): True}
BOARD |= {('path', (p, w, f + r)): True for p, r in (('White', '1'), ('Black', '8'))
          for w, files in (('kingside', 'efg'), ('queenside', 'cde')) for f in files}
BOARD |= {('to_move', ('White', '*')): True, ('alike', ('6', '6')): True,
          ('moved', ('White', 'king', '3')): 'king', ('moved', ('White', 'rook_h', '2')): 'rook_h', ('moved', ('White', 'rook_a', '4')): 'rook_a',
          ('attacks', ('Black', 'f1', '2')): 'f1', ('attacks', ('Black', 'c1', '4')): 'c1', ('blocked', ('White', 'kingside', '5')): 'blocked',
          ('alike', ('2', '6')): 'alike2', ('alike', ('4', '6')): 'alike4', ('en_passant', ('2',)): 'ep2', ('en_passant', ('6',)): 'ep6'}
def settle(facts, label, value):
    return {k: value if v == label else v for k, v in facts.items() if v != label or value}
# Together these two cover every record of BOARD.
STAYED, MOVED = settle(BOARD, 'king', None), settle(BOARD, 'king', True)
# One disagreement is enough here, so vary only what bears on it.
BLACK = {k: v for k, v in STAYED.items() if v is True or v in ('alike2', 'alike4')}
BLACK |= {('moved', ('Black', 'king', '3')): 'black_king'}

def main():
    runs = [(f'freeze, {c[1].split("(")[0]}', FREEZE_FACTS, [c], True, 'same answers') for c in FREEZE[::-1]] + [
            ('takings, one house', property_facts('house'), TAKINGS, True, 'same answers'),
            ('takings, a house and a farm', two_takings(), TAKINGS, False, 'the original merges two takings'),
            ('castling, White alone, king unmoved', STAYED, CASTLING, True, 'same answers'),
            ('castling, White alone, king moved', MOVED, CASTLING, True, 'same answers'),
            ('castling, Black may move the king', BLACK, CASTLING, False, 'the original cannot see Black lose a right')]
    ok = True
    # The runs share nothing. Three at a time leaves room for other work.
    with ThreadPoolExecutor(3) as pool:
        results = list(pool.map(lambda r: compare(re.split(r'[ ,]', r[0])[0], r[1], r[2]), runs))
    for (title, facts, claims, expected, meaning), (code, out) in zip(runs, results):
        good = (code == 0) == expected and (expected or 'fail' in out.lower())
        ok &= good
        bits = len({v for v in facts.values() if v is not True})
        print(f'{"ok" if good else "UNEXPECTED"}  {title}  ({2**bits} records)  {meaning if good else ""}')
        if not good or '-v' in sys.argv: print(out)
    return not ok

if __name__ == '__main__': sys.exit(main())
