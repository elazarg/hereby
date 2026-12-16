"""Generate development controls and adversarial contrasts from raw observations."""
from itertools import product
from pathlib import Path
import sys
from market import document
from cards import cards

atoms=list(product(['By','After'],['no','yes'],'012'))
# Representatives with the same marginal evidence on either side of the exchange.
pair=[[('After','no','2'),('After','yes','0')],[('After','no','0'),('After','yes','2')]]
def work():
    for i,n,rs in cards(): yield 'm'+i,n,rs
    for i,rs in enumerate(pair): yield 'pair'+str(i),list('DS'),rs
    for j,n in enumerate(['','D','S','DS']):
        for i,r in enumerate(atoms):
            yield f'one{j}-{i}',list(n),[r]
        yield f'span{j}',list(n),pair[0]+pair[1]
    yield 'twice',list('DS'),pair[0]+pair[0]

if __name__=='__main__':
    for name,n,rs in work():
        (Path(sys.argv[1])/f'{name}.framework').write_text(document(n,rs))
        print(name)
