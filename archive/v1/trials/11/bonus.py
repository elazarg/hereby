"""Run before and after adding a strict count over listed readings."""
from pathlib import Path
import sys,re
from market import document,root
from compare import read,compare,reference

text=(root/'BONUS.md').read_text()
items={}
for i,n,r in re.findall(r'(?m)^\| (1\d) \| ([^|]+) \| ([^|]+) \|$',text):
    items[i]=(n.split(' and '),[row[1:-1].split(', ') for row in r.split(' or ')])
answers={}
for line in text.split('## Key')[1].splitlines():
    if not line.startswith('| 1'): continue
    i,gs,e,h,d,s,b=[v.strip() for v in line.strip('|').split('|')]
    answers[i]=(gs.replace('+','').split(' / '),e,h,[int(d),int(s)],int(b))
assert list(items)==list(answers)==['10','11','12','13','14']

old='Keep "named and incurred" in every reading as "established allegation"'
new='Keep "named and incurred" in more than half of the listed readings as "established allegation"'
def generate(directory,revised):
    for i,(n,rs) in items.items():
        src=document(n,rs)
        if revised and int(i)>12:
            assert src.count(old)==1
            src=src.replace(old,new)
        (directory/f'b{i}.framework').write_text(src)
    if not revised: return
    # Repeat a single D-only account verbatim. The count is by listed reading.
    n,rs=items['13']
    (directory/'split.framework').write_text(document(n,rs+rs[:1]).replace(old,new))

def score(data):
    assert set(data)=={'b'+i for i in items}
    for i,(n,rs) in items.items():
        t=data['b'+i]['card']
        expected=reference(n,rs)
        compare(t,n,rs,expected)
        _,gs,_,e,h,k,b=expected
        assert (gs,e,h)==answers[i][:3]
        correct=(k,b)==answers[i][-2:]
        assert correct==(i!='13')
        print(f'{i} — {"/".join(gs)}, {e}, {h}, D {k[0]}, S {k[1]}, return {b}'+('' if correct else ' (key requires S 2, return 1)'))
    def profile(t):
        return {frozenset(map(tuple,row)) for row in t['card']['local']}
    assert profile(data['b13'])==profile(data['b14'])
    assert data['b13']['card']['common']==data['b14']['card']['common']
    print('Unchanged rule 3/3. Variant 1/2 by coincidence with the original rule. The required majority test is unavailable.')
    print('Cards 13 and 14 have identical sets of distinct result tables and identical summaries.')

if __name__=='__main__':
    if len(sys.argv)>1: generate(Path(sys.argv[1]),'--revised' in sys.argv)
    else: score(read(sys.stdin))
