"""Transcribe old control inputs. The second account is not fabricated."""
from pathlib import Path
import sys
d=Path(__file__).parent
target=Path(sys.argv[1])
# The two older generators both use a module named cards.
import subprocess
def run(file):
    return subprocess.check_output([sys.executable,'-B',d.parent/file,target],text=True)
run('10/cards.py')
run('11/watch.py')
(target/'market-jobs').write_text(run('11/generate.py'))
for name in list('123456789')+['swap','extra']:
    fields=((d.parent/'10/shared.fields') if name=='extra' else target/(name+'.fields')).read_text()
    # A single tower location now supplies both roles in the comparison.
    fields='\n'.join(x for x in fields.splitlines() if not x.startswith(('Complete "flare at"','Yes "flare at"')))
    if 'Field "' not in fields: fields+='\n\nReading "watch"'
    (target/(name+'.evidence')).write_text('Evidence\n'+fields+'\n')
desk=(d.parent/'10/desk.framework').read_text().split('\n\nEvidence\n')[1].split('\n\nRegister')[0]
(target/'desk.evidence').write_text('Evidence\n'+desk+'\n')
