from hashlib import sha256
from pathlib import Path
import sys

folder = Path('trials/04')
paths = ['Law/Rules.lean', 'Law/English.lean', 'Law/Draft.lean', 'Law/Inquiry.lean',
         'Law/Relations.lean', 'Law/Edits.lean', 'Law/Alternatives.lean', 'Relate.lean', 'relate']
paths += [str(folder / p) for p in ['draw.py', 'PROTOCOL.md', 'Control.lean',
          'desk.rules', 'desk.record', 'desk.law', 'desk.case']]
content = ''.join(f'{sha256(Path(p).read_bytes()).hexdigest()}  {p}\n' for p in paths)
seal = folder / 'frozen.sha256'
if sys.argv[1:] == ['--freeze']:
    with seal.open('x') as f:
        f.write(content)
elif sys.argv[1:] or seal.read_text() != content:
    sys.exit("Design has changed")
for book, low in [('BGB',164), ('IL Contracts',2)]:
    print(book, low + int(sha256((book+'\n'+content).encode()).hexdigest(),16) % 10)
