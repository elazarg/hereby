#!/usr/bin/env python3
"""score.py VERSION [first|corrected] · put the translated cases to one version and compare with the expected answers."""
import json,re,subprocess,sys,tempfile,os
from concurrent.futures import ThreadPoolExecutor
os.chdir(os.path.dirname(os.path.abspath(__file__)));D=sys.argv[1];F=f"{D}/facts.{(sys.argv+['corrected'])[2]}.json"
LAW=os.environ.get('LAW',os.path.abspath('../../../../.lake/build/bin/law'))
src=open(D+'/rules.law').read();sig={};fixed={}
for l in src.splitlines():
    m=re.match(r'(?:input|define)\s+([^\s(]+)\(([^)]*)\)',l)
    if m: sig[m[1]]=[a.split(':')[-1].strip() for a in m[2].split(',') if a.strip()]
    m=re.match(r'type\s+(\S+)\s*=\s*(.*)',l)
    if m: fixed[m[1]]=[x.strip() for x in m[2].split(',')]
roles=dict(re.findall(r'^role\s+(\S+)\s*=\s*(\S+)',src,re.M))
used={roles.get(t,t) for ts in sig.values() for t in ts}|set(re.findall(r':\s*([A-Z]\w*)',src));used={roles.get(t,t) for t in used}
exp={c['id']:c for c in json.load(open('cases.json'))};facts=json.load(open(F))
def num(x):
    m=re.fullmatch(r'\s*([\d,]+)\s*',str(x));return m and m[1].replace(',','')
def side(c,s):
    e=exp[c['id']];lines=c['both']+c.get(s,[]);q=c.get('ask_'+s) or c['ask'];ro={}
    calls=[re.search(r'([^\s(]+)\(([^)]*)\)',l) for l in lines]+[re.search(r'([^\s(]+)\(([^)]*)\)',q)]
    for m in calls:
        if not m or m[1] not in sig: return 'BAD '+str(m and m[0])
        for t,a in zip(sig[m[1]],[x.strip() for x in m[2].split(',')]):
            if a!='?': ro.setdefault(roles.get(t,t),set()).add(a.lstrip('@'))
    for x in ('expect','expectAfter'):
        if num(e[x]) and 'Amount' in used: ro.setdefault('Amount',set()).add(num(e[x]))
    if 'Amount' in used: ro.setdefault('Amount',set()).add('0')
    if 'Money' in used:   # version A: number types, and the lengths its notes call required
        for t in ('Money','Earning','Span'): ro.setdefault(t,set()).add('0')
        for x in ('expect','expectAfter'):
            if num(e[x]): ro['Money'].add(num(e[x]))
        ro.setdefault('Length',set()).update('two_weeks one_month two_months three_months four_months five_months six_months three_years sixty_days'.split())
    for x in c.get('members',[]): t,v=x.split(':');ro.setdefault(t.strip(),set()).add(v.strip())
    with tempfile.TemporaryDirectory() as T:
        ty=[f"type {t} = {', '.join(sorted(ro.get(t) or {'unused_'+t.lower()} if t not in ('Day','Amount') else ro.get(t) or {'19000101'},key=lambda z:(len(z),z)))}" for t in sorted(used) if t not in fixed]
        open(T+'/r.law','w').write('\n'.join(ty+[l if re.match(r'(yes|no|vary) ',l) else 'yes '+l for l in dict.fromkeys(lines)])+'\n')
        open(T+'/r.parts','w').write(f"book {os.path.abspath(D)}/rules.law\nbook {os.path.abspath(T)}/r.law\n")
        def ask(q):
            r=subprocess.run([LAW,'ask',T+'/r.parts',q],capture_output=True,text=True);return r.stdout.strip() or 'ERR '+r.stderr.strip()[-160:]
        if '?' not in q: return {'always':'yes','never':'no'}.get(a:=ask(q),a)
        m=calls[-1];t=sig[m[1]][[x.strip() for x in m[2].split(',')].index('?')];t=roles.get(t,t)
        out=[(v,ask(q.replace('?',v))) for v in fixed.get(t) or sorted(ro.get(t,[]),key=lambda z:(len(z),z))]
        bad=[a for v,a in out if a.startswith('ERR')]
        return bad[0] if bad else ' / '.join(v if a=='always' else f'{v} if {a}' for v,a in out if a!='never') or 'none'
norm=lambda x:re.sub(r'[^a-z0-9]','',str(x).lower().replace('two','2').replace('one','1').replace('three','3').replace('four','4').replace('five','5').replace('six','6').replace('months','month'))
def ok(e,g): return norm(e)==norm(g) or (e=='no' and g=='0') or (e=='yes' and g.isdigit() and g!='0') or (norm(e)=='0' and g in('none','no')) or (e=='undecided' and g not in('yes','no') and not g.startswith(('ERR','BAD')))
with ThreadPoolExecutor(5) as P: res=list(P.map(lambda c:(c,side(c,'first'),side(c,'second')),facts))
right=0
for c,a,b in res:
    e=exp[c['id']];g=(ok(e['expect'],a) or e['expect']=='disputed') and (ok(e['expectAfter'],b) or e['expectAfter']=='disputed');right+=g
    if not g or 'disputed' in (e['expect'],e['expectAfter']) or c.get('lacks'): print('ok  ' if g else 'MISS',c['id'],'§'+e['section'],'| expected',e['expect'],'→',e['expectAfter'],'| got',a,'→',b,'| lacks: '+c['lacks'] if c.get('lacks') else '')
print(right,'of',len(res))
