"""Write complete accounts exactly as printed on a card."""
from pathlib import Path
from cards import cards,root,names
import sys

def document(notice,rows):
    lines=[(root/'market.rules').read_text(),(root/'market.base').read_text().rstrip()]
    for t,p,x in rows:
        assert t in ['By','After'] and p in ['yes','no'] and x.isdigit() and str(int(x))==x
    amounts=sorted({'0','1','2'}|{x for t,p,x in rows},key=int)
    lines[1]=lines[1].replace(names('012'),names(amounts))
    lines.extend(f'Yes "notice names" for "stall", "{g}"' for g in notice)
    for i,(t,p,x) in enumerate(rows,1):
        lines.extend(['',f'Reading "{i}"'])
        for k,yes in [('after bell',t=='After'),('pass',p=='yes')]:
            lines.append(('Yes' if yes else 'No')+f' "{k}" for "stall"')
        lines.append(f'Yes "paid" for "stall", "{x}"')
    return '\n'.join(lines)+'\n'

if __name__=='__main__':
    for i,n,rs in cards():
        (Path(sys.argv[1])/f'm{i}.framework').write_text(document(n,rs))
