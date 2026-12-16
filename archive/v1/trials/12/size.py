"""Physical dimensions of complete rule sections, excluding evidence and terminal newlines."""
from pathlib import Path
import re
import sys

d=Path(__file__).parent
def stats(tag,name,text,roles):
    s=text.strip()
    lines=[l for l in s.splitlines() if l]
    mentions=sum(s.count('"'+r+'"') for r in roles)
    print(f'{tag:6} {name:9} {len(lines):5} {len(s):6} {max(map(len,lines)):7} {mentions:6}')

print('case   form      lines  chars longest  roles')
for k,old in [('market',[(11,'market.rules')]),('quay',[(10,'quay.rules'),(10,'quay.window'),(11,'roll.rules')])]:
    src=(d/(k+'.ruleset')).read_text()
    prior='\n\n'.join((d.parent/str(t)/n).read_text().strip() for t,n in old)
    names=re.findall(r'(?m)^  "([^"]+)" from "',src)
    expanded=(Path(sys.argv[1])/(k+'.long')).read_text().split('\n\nEvidence\n')[0]
    for form,s in [('previous',prior),('short',src),('expanded',expanded)]:
        stats(k,form,s,names)
