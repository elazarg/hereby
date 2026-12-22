#!/usr/bin/env python3
"""Compose a provision from what each declaration asserts and who is involved.

    say.py BOOK LANGUAGE [NAME ...]   print the provisions
    say.py --contract BOOK            list what the declarations leave unsaid

The grammar below knows kinds of assertion. It knows no predicate, book
or legal system. Words come from words/BOOK.json.
"""
import json, re, subprocess, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
LAW = HERE.parents[1] / '.lake/build/bin/law'

class Unsaid(Exception): pass

def load(path):
    r = subprocess.run([LAW, 'structure', path], capture_output=True, text=True)
    if r.returncode: raise SystemExit(r.stderr or r.stdout)
    return json.loads(r.stdout)

def contract(book):
    """Each finding needs a decision by the author. Nothing is guessed."""
    kinds = dict(book['types']['categories'])
    for d in book['inputs'] + book['relations']:
        roles, missing = d['roles'], []
        if d['name'] not in kinds: missing.append('kind of assertion')
        if not roles: missing.append('participants')
        elif any(len(n) < 2 for n, _ in roles): missing.append('field names')
        if missing: yield d['name'], missing

# --- One entry per language. {S} is the subject. V is the predicate's
# own words. A pair gives the positive and the negative.
ENGLISH = {
    'kinds': {
        'Event': ('{S} {past}', '{S} {not_past}'),
        'Status': ('{S} {now}', '{S} {not_now}'),
        'Assessment': ('{S} {now}', '{S} {not_now}'),
        'Obligation': ('{S} must {base}', '{S} need not {base}'),
        'Prohibition': ('{S} must not {base}', '{S} is not forbidden to {base}'),
        'Permission': ('{S} may {base}', '{S} has no permission to {base}'),
        'Breach': ('it was unlawful that {S} {past}', 'it was not unlawful that {S} {past}')},
    'if': ' if', 'or_if': 'or if', 'all': 'all of these hold:', 'any': 'at least one of these holds:', 'not': 'this is not so:',
    'some': 'for some {new}:', 'count': '{b} {many} meet this condition:', 'none': 'for no {new}:', 'is': '{a} {is} {b}', 'is_not': '{a} {isnt} {b}',
    'numbers': {'≥': 'at least', '≤': 'at most', '=': 'exactly', '>': 'more than', '<': 'fewer than'},
    'compare': {'≥': '{a} is at least {b}', '≤': '{a} is at most {b}', '>': '{a} is more than {b}', '<': '{a} is less than {b}'},
    'dates': {'≥': '{a} is {b} or later', '≤': '{a} is {b} or earlier', '>': '{a} is after {b}', '<': '{a} is before {b}'}}
HEBREW = {
    'kinds': {
        'Event': ('{S} {past}', '{S} לא {past}'),
        'Status': ('{S} {now}', '{S} {not_now}'),
        'Assessment': ('{S} {now}', '{S} {not_now}'),
        'Obligation': ('{S} {will}', '{S} {need_not} {to}'),
        'Prohibition': ('{S} לא {will}', 'לא נאסר על {S} {to}'),
        'Permission': ('{S} {may} {to}', '{S} {may_not} {to}'),
        'Breach': ('{S} {past} שלא כדין', '{S} לא {past} שלא כדין')},
    'if': ' אם', 'or_if': 'או אם', 'all': 'מתקיימים כל אלה:', 'any': 'מתקיים לפחות אחד מאלה:', 'not': 'לא מתקיים האמור כאן:',
    'some': 'לגבי {new} {any_of}:', 'count': '{b} {many} מקיימים את התנאי הבא:', 'none': 'אין {new} שלגביו:', 'is': '{a} {is} {b}', 'is_not': '{a} {isnt} {b}',
    'numbers': {'≥': 'לפחות', '≤': 'לכל היותר', '=': 'בדיוק', '>': 'יותר מ־', '<': 'פחות מ־'},
    'compare': {'≥': '{a} {is} לפחות {b}', '≤': '{a} {is} לכל היותר {b}', '>': '{a} עולה על {b}', '<': '{a} נמוך מ־{b}'},
    'dates': {'≥': '{a} {is} {b} או מאוחר יותר', '≤': '{a} {is} {b} או מוקדם יותר', '>': '{a} {is} אחרי {b}', '<': '{a} {is} לפני {b}'}}

def english_forms(w, noun):
    w = dict(w)
    for form, be, do in (('now', 'is ', 'does not '), ('past', 'was ', 'did not ')):
        if w.get(form, '').startswith(be): w['not_' + form] = be + 'not ' + w[form][len(be):]
        elif form in w and 'base' in w: w['not_' + form] = do + w['base']
    return w

def hebrew_forms(w, noun):
    """Two genders. The entry lists masculine then feminine where they differ."""
    f = noun.get('gender') == 'f'
    w = {k: v[f] if isinstance(v, list) else v for k, v in w.items()}
    now = w.get('now', '')
    copula, negative = ('היא', 'אינה') if f else ('הוא', 'אינו')
    if 'is' in w: w |= {'now': copula + ' ' + w['is'], 'not_now': negative + ' ' + w['is']}
    elif now: w = {'not_now': negative + ' ' + now, **w}
    return w | {'may': 'רשאית' if f else 'רשאי', 'may_not': negative + (' רשאית' if f else ' רשאי'),
                'need_not': negative + (' חייבת' if f else ' חייב')}

LANGUAGES = {'en': (ENGLISH, english_forms), 'he': (HEBREW, hebrew_forms)}

class Speaker:
    def __init__(self, book, words, language):
        self.words, self.language = words, language
        self.grammar, self.forms = LANGUAGES[language]
        self.kinds = dict(book['types']['categories'])
        self.fields = {d['name']: d['roles'] for d in book['inputs'] + book['relations']}

    def noun(self, name, new=False):
        entry = self.words['nouns'].get(name, {}).get(self.language)
        if not entry: raise Unsaid(f'noun {name}')
        return entry['new' if new else 'the'], entry

    def term(self, node, sort=None):
        if node[0] == 'role': return self.noun(node[1])
        entry = self.words['values'].get(node[1], {}).get(self.language)
        if entry is None: raise Unsaid(f'value {node[1]}')
        return (entry, {}) if isinstance(entry, str) else (entry['the'], entry)

    def call(self, name, args, negative=False):
        kind = self.kinds.get(name)
        if kind not in self.grammar['kinds']: raise Unsaid(f'kind of {name}')
        entry = self.words['predicates'].get(name)
        if not entry or self.language not in entry: raise Unsaid(f'words for {name}')
        fields = [f for f, _ in self.fields[name]]
        bound = dict(zip(fields, args))
        spoken = entry[self.language]
        # Every participant must be mentioned. Silence would hide a role.
        frame = json.dumps(spoken, ensure_ascii=False)
        lost = [f for f in fields if f != entry.get('subject') and '{' + f + '}' not in frame]
        if lost: raise Unsaid(f'{name} never mentions {", ".join(lost)}')
        subject, noun = self.term(bound[entry['subject']]) if entry.get('subject') else (spoken.get('subject', ''), spoken)
        slots = {f: self.term(a)[0] for f, a in bound.items()}
        forms = self.forms({k: v for k, v in spoken.items() if k != 'rest'}, noun)
        text = self.grammar['kinds'][kind][negative].format_map({'S': subject, **forms})
        # The complements follow the verb whichever form it took.
        if spoken.get('rest'): text += ' ' + spoken['rest']
        text = re.sub(r'\{(\w+)\}', lambda m: slots[m[1]], text)
        if self.language == 'he': text = re.sub(r'(?<!\S)([בלכ])־ה(?=\S)', r'\1', text)
        return text.strip()

    def test(self, x, mark):
        """Lines of (depth marker, text). Groups are numbered, never just indented."""
        g, op = self.grammar, x[0]
        def group(word, op):
            parts = []
            def flat(y):
                if y[0] == op: flat(y[1]); flat(y[2])
                else: parts.append(y)
            flat(x)
            return [(mark, g[word])] + [l for i, y in enumerate(parts, 1) for l in self.test(y, mark + (i,))]
        def local(word, y):
            new, noun = self.noun(y[1], True)
            return [(mark, g[word].format(new=new, any_of='כלשהי' if noun.get('gender') == 'f' else 'כלשהו'))] + self.test(y[3], mark + (1,))
        if op == 'and': return group('all', 'and')
        if op == 'or': return group('any', 'or')
        if op == 'some': return local('some', x)
        if op == 'call': return [(mark, self.call(x[1], x[2]))]
        if op == 'equal': return [(mark, self.pair(g['is'], x))]
        if op == 'compare' and x[2][0] == 'role' and x[3][0] in ('value', 'measured'):
            table = g['dates' if x[2][1] in self.words.get('dates', []) else 'compare']
            if x[1] in table: return [(mark, self.pair(table[x[1]], x[1:]))]
        if op == 'compare' and x[2][0] == 'count' and x[3][0] == 'value' and x[1] in g['numbers']:
            _, name, _, body = x[2]
            many = self.noun(name)[1].get('many')
            if not many: raise Unsaid(f'plural of {name}')
            total = f'{g["numbers"][x[1]]} {self.term(x[3])[0]}'.replace('־ ', '־')
            return [(mark, g['count'].format(b=total, many=many))] + self.test(body, mark + (1,))
        if op == 'not':
            y = x[1]
            if y[0] == 'call': return [(mark, self.call(y[1], y[2], True))]
            if y[0] == 'equal': return [(mark, self.pair(g['is_not'], y))]
            if y[0] == 'some': return local('none', y)
            return [(mark, g['not'])] + self.test(y, mark + (1,))
        raise Unsaid(f'no construction for {op}')

    def pair(self, frame, x):
        (a, noun), (b, _) = self.term(x[1]), self.term(x[2])
        copula = ('is', 'is not') if self.language == 'en' else ('היא', 'אינה') if noun.get('gender') == 'f' else ('הוא', 'אינו')
        return frame.format_map({'a': a, 'b': b, 'is': copula[0], 'isnt': copula[1]})

    def provision(self, rule):
        head = self.call(rule['name'], [['role', n] for n, _ in rule['roles']])
        lines = [head[0].upper() + head[1:]]
        for i, c in enumerate(rule['clauses']):
            lines[-1] += self.grammar['if'] if not i else ''
            if i: lines.append(self.grammar['or_if'])
            body = c['body']
            for name, sort in reversed(c['witnesses']): body = ['some', name, sort, body]
            for mark, text in self.test(body, ()):
                label = '.'.join(map(str, mark))
                lines.append('  ' * len(mark) + (label + ') ' if label else '  ') + text)
            lines[-1] += f'  [{c["label"]}]'
        return '\n'.join(lines)

def read(name, language):
    book = load(HERE / f'{name}.law')
    words = json.loads((HERE / f'words/{name}.json').read_text(encoding='utf-8'))
    return book, Speaker(book, words, language)

def main():
    args = sys.argv[1:]
    if args[:1] == ['--contract']:
        book = load(args[1])
        found = list(contract(book))
        for name, missing in found: print(f'{name}  needs  {", ".join(missing)}')
        print(f'{len(found)} of {len(book["inputs"]) + len(book["relations"])} declarations leave something unsaid')
        return
    book, speaker = read(args[0], args[1])
    for rule in book['relations']:
        if args[2:] and rule['name'] not in args[2:]: continue
        try: print(speaker.provision(rule) + '\n')
        except Unsaid as e: print(f'{rule["name"]} — left explicit, {e}\n')

if __name__ == '__main__': main()
