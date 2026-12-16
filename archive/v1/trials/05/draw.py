from hashlib import sha256
from pathlib import Path
import sys

d = Path('trials/05')
options = ['England and Wales s.9', 'Florida 732.502(1)', 'California 6110(c)',
           'New York 3-2.1(a)', 'Ohio 2107.03']
files = ['Law/' + f + '.lean' for f in
         ['Rules','English','Draft','Inquiry','Relations','Alternatives','Fields','Questions']]
files += ['Fields.lean','fields','trials/04/desk.rules','trials/04/desk.record',
          'trials/04/bgb.rules','trials/04/bgb.record']
files += [str(d/f) for f in ['PROTOCOL.md','draw.py','Control.lean','desk.fields',
                             'german.fields','accounts.rules','linked.fields','linked.record']]
manifest = ''.join(f'{sha256(Path(f).read_bytes()).hexdigest()}  {f}\n' for f in files)
seal = d/'frozen.sha256'
if sys.argv[1:] == ['--freeze']:
    with seal.open('x') as out:
        out.write(manifest)
elif sys.argv[1:] or seal.read_text() != manifest:
    sys.exit('Frozen files changed')
print(options[int(sha256(('witness\n'+manifest).encode()).hexdigest(),16) % len(options)])
