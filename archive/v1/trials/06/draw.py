from hashlib import sha256
from pathlib import Path
import sys

d = Path('trials/06')
options = ['s.1(3)', 's.9', 's.10(1)-(3)', 's.14', 's.16']
files = ['Law/' + f + '.lean' for f in
         ['Rules','English','Draft','Inquiry','Relations','Alternatives','Fields','Questions',
          'Review','Procedure','Protocol']]
files += ['Process.lean','process','trials/04/desk.rules','trials/05/desk.fields',
          'trials/05/revised.rules','trials/05/will.fields']
files += [str(d/f) for f in ['PROTOCOL.md','draw.py','Control.lean','development.txt',
    'registry.steps','referral.steps','unavailable.steps','indirect.steps','direct.steps']]
manifest = ''.join(f'{sha256(Path(f).read_bytes()).hexdigest()}  {f}\n' for f in files)
seal = d/'frozen.sha256'
if sys.argv[1:] == ['--freeze']:
    with seal.open('x') as out:
        out.write(manifest)
elif sys.argv[1:] or seal.read_text() != manifest:
    sys.exit('Frozen files changed')
print('UK FOIA 2000 as enacted', options[int(sha256(
    ('procedure\n'+manifest).encode()).hexdigest(),16) % len(options)])
