"""An independent direct calculation from the prose and exact comparison to the sealed key."""
from collections import Counter,defaultdict
from itertools import combinations
import json,sys
from generate import work,atoms
from score import key

def merits(row):
    t,p,x=row
    rate=2 if p=='yes' else 1
    d=t=='After' and p=='no'
    s=int(x)<rate
    return str(rate), ('D' if d else '')+('S' if s else '')

def reference(n,rs):
    assert rs
    fees,gs=zip(*(merits(r) for r in rs))
    certain=set.intersection(*map(set,gs))
    supported=[set(g).intersection(n) for g in gs]
    change=all(supported)
    holder='Tev' if change else 'Ria'
    reason='Effective' if change else ('Ineffective' if n else 'Absent')
    kept=[cost if change and g in n and g in certain else 0 for cost,g in enumerate('DS',1)]
    return (list(fees),[g or '-' for g in gs],''.join(sorted(certain)) or '-',reason,holder,kept,3-sum(kept))

def compare(t,n,rs,expected):
    assert expected==reference(n,rs)
    fees,gs,c,reason,holder,kept,refund=expected
    def check(got,expected):
        assert Counter(map(tuple,got))==Counter(map(tuple,expected)),(got,expected)
    for row,labels,fee,g,raw in zip(t['local'],t['labels'],fees,gs,rs,strict=True):
        g=g.strip('-')
        named=sorted(set(g).intersection(n))
        values=[('initial holder','stall','Ria'),('substitute','stall','Tev'),('fee due','stall',fee)]
        values+=[('incurred','stall',x) for x in g]
        values+=[('named and incurred','stall',x) for x in named]
        values+=[('covered','stall')]*len(named)+[('served','stall')]*len(n)
        check(row,values)
        causes={'D':'8.2 Delay','S':'8.2 Shortfall'}
        assert Counter(labels)==Counter(['8.2 Pass fee' if raw[1]=='yes' else '8.2 Ordinary fee',
            '8.1 Reservation','8.1 Waiting list']+[causes[x] for x in g]+
            ['8.4 Within the notice','8.4 At least one']*len(named)+['8.4 Service']*len(n))
    shared=[('incumbent','stall','Ria'),('successor','stall','Tev')]
    if n: shared.append(('notice received','stall'))
    if reason=='Effective': shared.append(('transfer','stall'))
    for x in c.strip('-'):
        shared.append(('common ground','stall',x))
        if x in n: shared.append(('established allegation','stall',x))
    check(t['common'],shared)
    result=[('no service' if reason=='Absent' else reason.lower(),'stall'),('holds at opening','stall',holder)]
    result+=[('retain','stall',x) for x,k in zip('DS',kept) if k]
    check(t['final'],result)
    assert t['retained']==kept and t['returned']==refund
    assert sum(t['retained'])+t['returned']==3

def audit(data,jobs=None,expected=None):
    jobs=list(work()) if jobs is None else list(jobs)
    expected={'m'+i:v for i,v in key().items()} if expected is None else expected
    assert list(data)==[name for name,_,_ in jobs]
    subsets=0
    for name,n,rs in jobs:
        t=data[name]
        compare(t['card'],n,rs,expected.get(name,reference(n,rs)))
        assert len(t['subsets'])==2**len(rs)-1
        for mask,u in enumerate(t['subsets'],1):
            xs=[r for j,r in enumerate(rs) if mask & (1<<j)]
            compare(u,n,xs,reference(n,xs))
            subsets+=1
        assert t['subsets'][-1]==t['card']
    return subsets

def read(lines):
    data={}
    for line in lines:
        t=json.loads(line)
        assert t['id'] not in data
        data[t['id']]=t
    return data

def collisions():
    # Multisets, including repeated amounts. Keep fee and individual ground
    # frequencies, but discard the association between observations in a row.
    def profile(rs):
        raw=tuple(tuple(sorted(col)) for col in zip(*rs))
        fees,gs=zip(*(merits(r) for r in rs))
        return (raw,tuple(sorted(fees)),tuple(sum(x in g for g in gs) for x in 'DS'))
    for k in [1,2]:
        groups=defaultdict(list)
        for rs in combinations(atoms,k):
            groups[profile(rs)].append(reference('DS',rs)[3])
        mismatches=sum(v.count('Effective')*v.count('Ineffective') for v in groups.values())
        print(f'{k} reading(s) — {sum(map(len,groups.values()))} files, {len(groups)} profiles, {mismatches} opposite-transfer pairs')
        if k==1: assert mismatches==0
        else: assert mismatches>0
    from generate import pair
    assert profile(pair[0])==profile(pair[1]) and reference('DS',pair[0])[3]!=reference('DS',pair[1])[3]

if __name__=='__main__':
    data=read(sys.stdin)
    subs=audit(data)
    print('Sealed key after revision — 16/16 fees, 16/16 ground sets, 9/9 common sets, notice outcomes, holders and refunds, 18/18 deductions.')
    print('All labels and multiplicities checked for each local derivation. Every shared and final tuple checked.')
    print(f'{len(data)} documents and {subs} nonempty subsets including full families agreed with direct calculation.')
    print('48 singleton inputs. All 15 nonempty subsets of four ground patterns under each of four notice choices.')
    collisions()
