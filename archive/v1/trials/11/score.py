"""Score the pinned key separately from result generation."""
from pathlib import Path
from cards import cards

root=Path(__file__).parent
def key():
    rows={}
    for line in (root/'KEY.md').read_text().splitlines():
        if not line.startswith('| ') or not line[2].isdigit(): continue
        i,f,g,common,n,h,d,s,b=(x.strip() for x in line.strip('|').split('|'))
        def codes(x):
            return x.replace('Both','DS').replace('neither','-').replace('Neither','-').replace(' ','')
        rows[i]=(f.split(' / '),codes(g).split('/'),codes(common),n,h,[int(d),int(s)],int(b))
    assert list(rows)==list('123456789')
    return rows

if __name__=='__main__':
    cases={i:(n,r) for i,n,r in cards()}
    expected=key()
    results={}
    for line in (root/'first.txt').read_text().splitlines():
        label,i,g,named,e,d,s=line.split('|')
        notice,readings=cases[i]
        fee,grounds,c,notice_effect,holder,charges,balance=expected[i]
        assert len(readings)==len(g.split('/'))==len(named.split('/'))==len(grounds)==len(fee)
        pred={'Transfer to Tev':('Tev',True),
              'No transfer, Ria retains on divided support':('Ria',False),
              'No transfer, Ria retains without support':('Ria',False)}[e]
        def exact(x,y): return sum(a==b for a,b in zip(x,y,strict=True))
        matches=exact(g.split('/'),grounds)
        named_matches=exact(named.split('/'),[''.join(x for x in gs if x in notice) or '-' for gs in grounds])
        rows=results.setdefault(label,{})
        assert i not in rows
        rows[i]=[len(readings),matches,named_matches,int(pred[1]==(notice_effect=='Effective')),
                 int(pred[0]==holder),exact([int(x.split()[0]) for x in [d,s]],charges)]
    assert len(results)==4
    for label,rows in results.items():
        assert list(rows)==list(cases)
        t,g,n,e,h,d=map(sum,zip(*rows.values()))
        if label=='original': assert t==g==n==16 and e==h==9 and d==18
        diff=[i for i,(k,a,b,u,v,w) in rows.items() if (a,b,u,v,w)!=(k,k,1,1,2)]
        print(f'{label} — grounds {g}/{t}, named {n}/{t}, transfer {e}/9, holder {h}/9, two extra passes {d}/18')
        if diff: print('  Distinguished on cards '+', '.join(diff))
    print('Single document outputs no separate deductions or refund. No service is an input, not a distinct disposition.')
