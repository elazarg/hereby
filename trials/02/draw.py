"""Select exactly one article after the second protocol is frozen."""
from pathlib import Path
from hashlib import sha256
import sys

base = Path('trials/02')
files = ['trials/01/frozen.sha256', 'trials/01/first.sha256',
         'experiments/Schemas.lean', 'trials/01/Second.lean',
         'trials/02/PROTOCOL.md', 'trials/02/draw.py']
manifest = ''.join(f'{sha256(Path(f).read_bytes()).hexdigest()}  {f}\n' for f in files)
if sys.argv[1:] == ['--freeze']:
    with (base/'frozen.sha256').open('x') as handle:
        handle.write(manifest)
elif sys.argv[1:] or (base/'frozen.sha256').read_text() != manifest:
    sys.exit('The frozen inputs differ.')
print('ECHR', 2 + int(sha256(manifest.encode()).hexdigest(), 16) % 11)
