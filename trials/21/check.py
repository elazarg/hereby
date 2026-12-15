"""Exercise exit codes, priority ties, diagnostics and finite plan witnesses."""
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory

root = Path(__file__).resolve().parents[2]
examples = root / "examples/compatibility"
lean, register_data = sys.argv[1:]

def cli(src, cmd, expected=0, *extra, lang="--en"):
    with TemporaryDirectory() as temp:
        path = Path(temp) / "case.book"
        path.write_text(src)
        p = subprocess.run([lean, "--run", root / "Book.lean", lang, cmd, path, *extra],
                           capture_output=True, text=True)
        assert p.returncode == expected, (cmd, p.returncode, p.stderr, p.stdout[:500])
        return p.stdout if expected != 3 else p.stderr

archive = (examples / "archive.book").read_text()
trace = cli(archive, "run").split('Reading "')[1:]
assert [(' may ' in row, ' must not ' in row) for row in trace] == [
    (False, True), (False, True), (True, False), (True, True)]
report = cli(archive, "conflicts", 1)
assert 'Reading "consent and hold"' in report and 'permission vs prohibition' in report
assert report.count('rank = "1"') == 2 and report.endswith("= 1\n")
assert cli(cli(archive, "expand", lang="--he"), "articles") == archive
stronger = archive.replace('position has value deny\n      and rank has value 1',
                           'position has value deny\n      and rank has value 2')
assert cli(stronger, "conflicts").endswith("= 0\n")
last = cli(stronger, "run").split('Reading "')[-1]
assert " may " not in last and " must not " in last

notice = (examples / "notice.book").read_text()
assert cli(notice, "conflicts").endswith("= 0\n")
blocked = cli(notice, "plans", 1)
assert "0/4" in blocked and blocked.count("Meets the rest") == 3
assert cli(cli(notice, "articles", lang="--he"), "plans", 1) == blocked
assert "0/4" in cli(notice, "plans", 1, lang="--he")
allowed = notice.replace('Yes "email barred"', 'No "email barred"')
assert 'Witness — "post" = none / "email" = "A"' in cli(allowed, "plans")
assert 'without named readings' in cli(archive, 'plans', 3)
shift = (examples / "shift.book").read_text()
assert "0/3" in cli(shift, "plans", 1)
assert "1/4" in cli(shift.replace("at most one", "any subset"), "plans")
assert "no alternatives" in cli(shift.replace("at most one", "exactly 3"), "plans", 3)
# Uncovered items are unknown without a completeness declaration.
partial = shift.replace('choose at most one of "East", "West"', 'choose any subset of "East"')
assert "no finding" in cli(partial, "plans", 3)
quay = (root / "trials/12/quay.ruleset").read_text()
assert "Unresolved" in cli(quay, "conflicts", 2, register_data, "at", "9", "8")
assert "Unresolved" not in cli(quay, "conflicts", 0, register_data, "at", "9", "9")
print("Audit CLI passed. Priority ties, all exit codes, incomplete data and bounded choices.")
