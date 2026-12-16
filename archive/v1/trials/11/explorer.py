"""Generate a self-contained reading exercise. Every displayed decision comes from Lean."""
from pathlib import Path
import json,subprocess,sys,tempfile
from compare import audit,read
from market import document,root
from generate import work
from bonus import generate,items,old,new
from majority import amounts,cross

repo=root.parents[1]
def run(directory,names):
    raw=subprocess.check_output(['lake','env','lean','--run','trials/11/Revision.lean',
                                 str(directory),*names],cwd=repo,text=True)
    return read(raw.splitlines())
if len(sys.argv)==3:
    with open(sys.argv[1]) as f: original=read(f)
    with open(sys.argv[2]) as f: follow=read(f)
elif len(sys.argv)==1:
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run(['lake','build','Law.Across'],cwd=repo,stdout=sys.stderr,check=True)
        for ident,n,r in work():
            (Path(tmp)/f'{ident}.framework').write_text(document(n,r))
        original=run(tmp,[i for i,_,_ in work()])
        generate(Path(tmp),True)
        follow=run(tmp,['b'+i for i in items]+['split'])
else:
    raise SystemExit('python3 -B trials/11/explorer.py > market.html')
audit(original)
data={}
def add(ident,n,rs,raw,majority=False):
    src=document(n,rs)
    if majority: src=src.replace(old,new)
    outcomes=[None]
    assert len(raw['subsets'])==2**len(rs)-1
    for mask,t in enumerate(raw['subsets'],1):
        selected=[r for j,r in enumerate(rs) if mask&(1<<j)]
        assert amounts(t)==cross(n,selected,majority)
        gs,e,h,k,b=amounts(t)
        outcomes.append(dict(notice=e,holder=h,kept=k,balance=b,shared=t['common'],final=t['final']))
    rows=[]
    for r,ls in zip(rs,raw['card']['local'],strict=True):
        [fee]=[x[-1] for x in ls if x[0]=='fee due']
        rows.append(dict(time=r[0],extended=r[1],paid=r[2],fee=fee,
            grounds=[x[-1] for x in ls if x[0]=='incurred'],named=[x[-1] for x in ls if x[0]=='named and incurred']))
    data[ident]=dict(rows=rows,notice=n,source=src,majority=majority,results=outcomes)
for ident,n,r in work():
    if ident.startswith(('pair','m')): add(ident,n,r,original[ident])
for i,(n,r) in items.items():
    add('b'+i,n,r,follow['b'+i],int(i)>12)
n,r=items['13']
add('split',n,r+r[:1],follow['split'],True)
template=(root/'explorer.template.html').read_text()
assert template.count('__CARDS__')==1
print(template.replace('__CARDS__',json.dumps(data,ensure_ascii=False,separators=(',',':')).replace('<',r'\u003c')))
