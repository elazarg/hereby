"""Post-run diagnostic. Which alternative semantics can this sample distinguish?"""
from pathlib import Path
import json

def replay(case,mode):
    state = {(a,p):n for a,ns in case["opening"].items() for p,n in zip("ABC",ns,strict=True)}
    paid,denied,snapshots = [],[],[]
    for t in "pqr":
        current = [e for e in case["events"] if e[5]==t and (e[6] or mode=="ignore authorization")]
        if mode=="sequential":
            for k,a,s,r,n,*_ in current:
                if state[a,s]>=n:
                    paid.append(k)
                    state[a,s]-=n
                    state[a,r]+=n
                else:
                    denied.append(k)
        elif mode=="early receipts":
            for a,s in dict.fromkeys((e[1],e[2]) for e in current):
                group = [e for e in current if e[1:3]==[a,s]]
                fits = sum(e[4] for e in group)<=state[a,s]
                for k,_,_,r,n,*_ in group:
                    if fits:
                        paid.append(k)
                        state[a,s]-=n
                        state[a,r]+=n
                    else:
                        denied.append(k)
        else:
            left = state.copy()
            for k,a,s,r,n,*_ in current:
                group = [e for e in current if e[1:3]==[a,s]]
                demand = n if mode=="first fits" else sum(e[4] for e in group)
                budget = left[a,s]
                if demand<budget or (demand==budget and mode!="strict inequality"):
                    paid.append(k)
                    state[a,s]-=n
                    state[a,r]+=n
                    if mode=="first fits":
                        left[a,s]-=n
                else:
                    denied.append(k)
        snapshots.extend([a,p,t,str(v)] for (a,p),v in state.items())
    return (sorted(paid),sorted(denied),sorted(snapshots))

cases = json.loads(Path(__file__).with_name("heldout.json").read_text())["cases"]
for mode in ["baseline","ignore authorization","strict inequality","first fits","early receipts","sequential"]:
    different = sum(replay(c,mode)!=tuple(sorted(c[k]) for k in ("accepted","rejected","balances")) for c in cases)
    print(f"{mode}: {different}/{len(cases)} differ")
    assert (different==0)==(mode=="baseline")
