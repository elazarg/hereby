"""Transcribe the supplied table. No classifications or answers are computed here."""
from pathlib import Path
import re,sys
root=Path(__file__).parent

def cards():
    for i,n,readings in re.findall(r'(?m)^\| (\d+) \| ([^|]+) \| ([^|]+) \|$',(root/'CHECKLIST.md').read_text()):
        notice=[] if n=='None' else n.split(' and ')
        rows=[row[1:-1].split(', ') for row in readings.split(' or ')]
        assert set(notice)<=set('DS') and all(t in ['After','By'] and p in ['yes','no'] and c.isdigit() for t,p,c in rows)
        yield i,notice,rows

def names(xs):
    return ', '.join('"'+v+'"' for v in xs)

def first(notice,rows):
    keys=[str(i+1) for i in range(len(rows))]
    amounts=sorted({'0','1','2'} | {r[2] for r in rows},key=int)
    ls=['Domain "accounts" contains '+names(keys),
        'Domain "grounds" contains "D", "S"',
        'Domain "starts" contains "open"','Domain "ends" contains "close"',
        'Domain "events" contains "instant"', 'Domain "crowns" contains '+names(amounts),
        'Domain "stalls" contains "stall"',
        'At 0 in "starts" place "open"','At 0 in "ends" place "close"','At 0 in "events" place "instant"']
    ls.extend(f'At {x} in "crowns" place "{x}"' for x in amounts)
    ls.extend(f'Complete "{name}"' for name in ['check','selected','delay','shortfall','check-in occurred',
                                              'after bell','pass','paid','ordinary rate','extended rate','notice names'])
    def fact(k,*args):
        ls.append(f'Yes "{k}" for '+names(args))
    fact('delay','D')
    fact('shortfall','S')
    fact('check-in occurred','instant')
    fact('ordinary rate','1')
    fact('extended rate','2')
    for g in notice: fact('notice names','stall',g)
    for r,(t,p,x) in zip(keys,rows):
        for g in 'DS': fact('check',r,g,'open','close')
        if t=='After': fact('after bell',r)
        if p=='yes': fact('pass',r)
        fact('paid',r,x)
    ls+=['Field "record" fills "reading" in "selected"','  choose one of '+names(keys)]
    return '\n'.join(ls)+'\n'

if __name__=='__main__':
    assert [i for i,_,_ in cards()]==list('123456789')
    for i,n,r in cards():
        (Path(sys.argv[1])/f'm{i}.fields').write_text(first(n,r))
