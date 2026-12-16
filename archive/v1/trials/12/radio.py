"""Translate the supplied rosters literally. The rule file decides every outcome."""
from pathlib import Path
import re,sys
from collections import defaultdict

root=Path(__file__).parent
def cards():
    data=defaultdict(list)
    for line in (root/'CHECKLIST.md').read_text().splitlines():
        if not re.match(r'^\| [1-5] \|',line): continue
        i,a,*facts=[s.strip() for s in line.strip('|').split('|')]
        assert len(facts)==4
        data[i].append((a,[x.replace('–','') for x in facts]))
    assert [len(data[i]) for i in '12345']==[2,3,2,2,2]
    return data

def evidence(rows):
    text=['Evidence','Domain "shows" contains "Opening"','Domain "clips" contains "Bell", "Rain"',
          'Domain "staff" contains "Ada", "Ben", "Cy"',
          'Complete "on the show"','Complete "edited"','Complete "heard"',
          'Yes "on the show" for "Opening", "Bell"','Yes "on the show" for "Opening", "Rain"']
    roster=dict(A='Ada',B='Ben',C='Cy')
    for tag,facts in rows:
        text+=['',f'Reading "{tag}"']
        for clip,who in [('Bell',facts[:2]),('Rain',facts[2:])]:
            for predicate,letters in zip(['edited','heard'],who,strict=True):
                for letter in letters:
                    text.append(f'Yes "{predicate}" for "{clip}", "{roster[letter]}"')
    return '\n'.join(text)+'\n'

def versions():
    s=(root/'radio.ruleset').read_text()
    head=next(line for line in s.splitlines() if 'under "Schedule"' in line)
    amended=(root/'amendment.txt').read_text().rstrip()
    def change(line):
        return s.replace(head,line)
    yield 'original',s
    yield 'amended',change(amended)
    yield 'self',s.replace(' and "editor" differs from "listener"','')
    yield 'coeditor',s.replace('"editor" differs from "listener"','not "edited" using "listener" as "editor"')
    yield 'ready',change('    under "Schedule" if every reading supports "ready"')
    yield 'same-editor',change('    under "Schedule" for some "clip", "listener", "editor" if every reading supports "joint"').replace(
        '  "can vouch" for "show", "clip", "listener"\n    under "Vouch" for some "editor"',
        '  "joint" for "show", "clip", "listener", "editor"\n    under "Joint"').replace(
        '  "backed" for', '  "can vouch" for "show", "clip", "listener"\n    under "Vouch" for some "editor" if "joint"\n  "backed" for')

if __name__=='__main__':
    target=Path(sys.argv[1])
    for i,rows in cards().items(): (target/f'r{i}.evidence').write_text(evidence(rows))
    for version,rules in versions(): (target/(version+'.ruleset')).write_text(rules)
