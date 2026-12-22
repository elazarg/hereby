#!/usr/bin/env python3
"""Write one annotation packet per book: rules in notation and the cited sections."""
import json, re, sys
from pathlib import Path

def show(x):
    op = x[0]
    if op == 'role': return x[1]
    if op == 'value': return '@' + x[1]
    if op == 'measured': return f'{x[1]}:{x[2]}'
    if op == 'call': return f'{x[1]}({", ".join(map(show, x[2]))})'
    if op == 'equal': return f'{show(x[1])} = {show(x[2])}'
    if op == 'compare': return f'{show(x[2])} {x[1]} {show(x[3])}'
    if op == 'not': return f'not {show(x[1])}'
    if op in ('and', 'or'): return f'({show(x[1])} {op} {show(x[2])})'
    if op in ('some', 'every', 'count'): return f'{op} {x[1]}:{x[2]} ({show(x[3])})'
    if op in ('add', 'sub', 'mul'): return f'({show(x[1])} {op} {show(x[2])})'
    return json.dumps(x, ensure_ascii=False)

def sections(text):
    marks = [(m[1], m.start()) for m in re.finditer(r'^\s*(\d+[א-ת]{0,3}\d*)\.', text, re.M)]
    return [(n, text[a:b].strip()) for (n, a), (_, b) in zip(marks, marks[1:] + [('', len(text))])]

def main():
    journal, sample, out = Path(sys.argv[1]), json.load(open(sys.argv[2], encoding='utf-8')), Path(sys.argv[3])
    for i, b in enumerate(sample, 1):
        parts = sections((journal / b['book'] / 'text.he.txt').read_text(encoding='utf-8'))
        lines = [f'# {b["book"]}', '', '## Provisions']
        cited = []
        for p in b['provisions']:
            lines.append(f'define {p["name"]}({", ".join(":".join(r) for r in p["roles"])})')
            if p['coverage']: lines.append('  covers ' + show(p['coverage']))
            for c in p['clauses']:
                w = ''.join(f' for {a}:{s}' for a, s in c['witnesses'])
                lines.append(f'  under "{c["label"]}"{w} if {show(c["body"])}')
                cited += re.findall(r'\d+[א-ת]{0,3}\d*', c['label'].split(' ')[0])
        lines += ['', '## Declarations to annotate']
        for d in b['declarations']:
            lines.append(f'{"input" if d["input"] else "define"} {d["name"]}({", ".join(s if not n else n + ":" + s for n, s in d["roles"])})')
        lines += ['', '## Cited sections']
        for n in dict.fromkeys(cited):
            for k, t in parts:
                if k == n: lines.append(t[:3500] + (' …[cut]' if len(t) > 3500 else '')); lines.append('')
        (out / f'{i:02}.md').write_text('\n'.join(lines), encoding='utf-8')
if __name__ == '__main__': main()
