"""Compare the frozen traces against the separate author key."""
import json,re,sys
from radio import root,cards

def key():
    text=(root/'KEY.md').read_text()
    triples={}
    for i,tag,answer,raw in re.findall(r'(?m)^\| ([1-5]) \| ([abc]) \| (Yes|No) \| (.*) \|$',text):
        ts=sorted(re.findall(r'\((Bell|Rain), ([ABC]), ([ABC])\)',raw))
        assert (answer=='Yes')==bool(ts)
        triples[int(i),tag]=(answer=='Yes',ts)
    # Hand transcription of the exact sets in the two prose columns below.
    choices={'original':[[('Bell','A')],[],[],[],[]],
             'amended':[[('Bell',)],[('Bell',)],[('Bell',),('Rain',)],[],[]]}
    rows=re.findall(r'(?m)^\| ([1-5]) \| (Schedule\.|Leave unscheduled\.).*? \| (Schedule\.|Leave unscheduled\.)',text)
    assert len(rows)==5 and len(triples)==11
    for i,l,r in rows:
        for mode,ans in zip(choices,[l,r]):
            assert bool(choices[mode][int(i)-1])==(ans=='Schedule.')
    return triples,choices

def observation(t):
    rows=[]
    for hs in t['readings']:
        vs=[h['roles'] for h in hs if h['clause']=='Vouch']
        ts=sorted((r['clip'],r['listener'][0],r['editor'][0]) for r in vs)
        rows.append((any(h['relation']=='ready' for h in hs),ts))
    assert t['outcomes'] and all(h['tuple']==['Opening'] for h in t['outcomes'])
    yes=all(h['relation']=='schedule' for h in t['outcomes'])
    if not yes: assert [h['relation'] for h in t['outcomes']]==['leave unscheduled']
    support=sorted(tuple(v if k=='clip' else v[0] for k in ('clip','listener','editor') if (v:=h['roles'].get(k)))
                   for h in t['outcomes'] if h['relation']=='schedule')
    return rows,yes,support

def read(stream):
    out={}
    for l in stream:
        t=json.loads(l)
        k=(t['mode'],t['card'])
        assert k not in out
        out[k]=t
    assert len(out)==30
    return out

def score(out):
    ts,qs=key()
    for mode in ['original','amended','self','coeditor','same-editor','ready']:
        truth='amended' if mode in ('ready','amended') else 'original'
        local=[]; outcomes=[]; sets=[]
        for i,records in cards().items():
            i=int(i)
            t=out[mode,i]
            rows,yes,support=observation(t)
            for (tag,_),row in zip(records,rows,strict=True):
                if ts[i,tag]!=row: local.append(str(i)+tag)
            target=qs[truth][i-1]
            if yes!=bool(target): outcomes.append(i)
            if target!=support: sets.append(i)
            if mode in qs:
                assert t['readings']==out['original',i]['readings']
                print(f'{mode} {i} — '+('schedule' if yes else 'leave unscheduled')+
                      (' via '+', '.join(' + '.join(x) for x in support) if support else ''))
        if mode in qs:
            assert not (local or outcomes or sets)
            print('  Ready and every supporting triple 11/11. Decisions and exact qualifying sets 5/5.')
        else:
            assert local or outcomes
            print(f'{mode} against {truth} — changed account observations {local}, changed decisions {outcomes}')

if __name__=='__main__': score(read(sys.stdin))
