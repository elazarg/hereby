#!/usr/bin/env python3
"""Draw provisions from register books, with every declaration they call.

    sample.py JOURNAL SEED BOOKS PER_BOOK [TESTS] > sample.json

TESTS keeps only provisions with at least that many tests.
"""
import hashlib, json, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]
LAW = ROOT / '.lake/build/bin/law'

def rank(seed, *parts): return hashlib.sha256('\0'.join((seed, *parts)).encode()).hexdigest()
def calls(x):
    if isinstance(x, list):
        if x[:1] == ['call'] and len(x) == 3 and isinstance(x[1], str): yield x[1]
        for y in x: yield from calls(y)
def structure(path):
    r = subprocess.run([LAW, '--lexicon', ROOT / 'lexicons/he.txt', 'structure', path], capture_output=True, text=True, timeout=100)
    return json.loads(r.stdout) if r.returncode == 0 else None

def main():
    journal, seed, books, each = Path(sys.argv[1]), sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
    least = int(sys.argv[5]) if len(sys.argv) > 5 else 0
    names = sorted((p.name for p in journal.iterdir() if (p / 'rules.law').exists()), key=lambda n: rank(seed, n))[:books * 3 if least else books]
    with ThreadPoolExecutor(3) as pool: docs = list(pool.map(lambda n: structure(journal / n / 'rules.law'), names))
    out = []
    for name, doc in zip(names, docs):
        if not doc: out.append({'book': name, 'error': 'not parsed'}); continue
        known = {d['name']: d for d in doc['inputs'] + doc['relations']}
        size = lambda r: len(list(calls([k['body'] for k in r['clauses']])))
        chosen = sorted((r for r in doc['relations'] if size(r) >= least), key=lambda r: rank(seed, name, r['name']))[:each]
        if not chosen or len(out) == books: continue
        used = dict.fromkeys(c for r in chosen for c in [r['name'], *calls([r['coverage'], [k['body'] for k in r['clauses']]])])
        kinds = dict(doc['types']['categories'])
        out.append({'book': name, 'definitions': len(doc['relations']), 'inputs': len(doc['inputs']), 'provisions': chosen,
                    'declarations': [{'name': n, 'roles': known[n]['roles'], 'input': 'mode' in known[n], 'category': kinds.get(n)} for n in used if n in known],
                    'unresolved': [n for n in used if n not in known]})
    json.dump(out, sys.stdout, ensure_ascii=False, indent=1)
if __name__ == '__main__': main()
