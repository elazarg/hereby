"""Check the revised counts including all subfamilies and a repeated account."""
import sys
from bonus import items,answers
from compare import read,reference

def amounts(t):
    outcomes={'no service':'Absent','effective':'Effective','ineffective':'Ineffective'}
    [e]=[outcomes[x[0]] for x in t['final'] if x[0] in outcomes]
    [h]=[x[2] for x in t['final'] if x[0]=='holds at opening']
    gs=[''.join(sorted(x[2] for x in r if x[0]=='incurred')) or '-' for r in t['local']]
    return gs,e,h,t['retained'],t['returned']

def cross(n,rs,majority):
    _,gs,_,eff,h,kept,b=reference(n,rs)
    if majority:
        kept=[cost if eff=='Effective' and g in n and sum(g in x for x in gs)>len(rs)//2 else 0
              for cost,g in enumerate('DS',1)]
    return gs,eff,h,kept,3-sum(kept)

if __name__=='__main__':
    data=read(sys.stdin)
    assert set(data)=={'b'+i for i in items}|{'split'}
    subsets=0
    for name,t in data.items():
        if name=='split':
            n,r=items['13']
            rs=r+r[:1]
            majority=True
            assert amounts(t['card'])[-1]==3
        else:
            i=name[1:]
            n,rs=items[i]
            majority=int(i)>12
            assert amounts(t['card'])==answers[i]
        assert len(t['subsets'])==2**len(rs)-1 and t['subsets'][-1]==t['card']
        for mask,sub in enumerate(t['subsets'],1):
            selected=[r for i,r in enumerate(rs) if mask & (1<<i)]
            assert cross(n,selected,majority)==amounts(sub)
            subsets+=1
    print('One scope edit — both majority decisions, holders, deductions and returns match. Original extra cards still pass.')
    print(f'{subsets} nonempty subsets checked, including the full families.')
    print('On card 13, repeating the first account under a fresh name changes the return from 1 to 3.')
