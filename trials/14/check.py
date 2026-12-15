"""Compare the actual CLI with a forward state machine over three periods."""
from itertools import product
from pathlib import Path
import re, subprocess, sys, tempfile

lean = sys.argv[1]
def cli(cmd, path, lang=(), ok=True):
    p = subprocess.run([lean,"--run","Book.lean",*lang,cmd,path],text=True,capture_output=True)
    assert (p.returncode == 0) == ok, (p.stderr,p.stdout[:500])
    return p.stdout

def rows(text, label):
    return [re.findall(r'^  "'+label+r'" for "([^"]+)", "([^"]+)" under ',r,re.M)
            for r in text.split("Reading ")[1:]]

with tempfile.TemporaryDirectory() as tmp:
    path = Path(tmp)/"client.book"
    for name in ["mandate","authority","filing"]:
        original = Path("examples")/(name+".book")
        path.write_text(cli("expand",original,["--he"]))
        assert cli("shorten",path,["--en"]) == original.read_text()
        assert cli("run",original) == cli("run",path,["--en"])
    authority = cli("run",Path("examples/authority.book")).split("Reading ")[1:]
    assert len(authority) == 2
    assert [re.findall(r'^  "continued effect toward" for (.*?) under ',r,re.M) for r in authority] == [
        ['"letter B", "B", "sale"'],[]]
    assert all('"effective" for "letter B", "sale"' in r for r in authority)
    original = Path("examples/filing.book")
    filing = original.read_text()
    assert rows(cli("run",original),"statement still effective") == [
        [("G","later")],[("F","later"),("G","later")]]
    for invalid in [
        filing.replace(' providing "ends"',''),
        filing.replace('providing "ends"','providing "inspect"'),
        filing.replace('providing "ends"','providing "ends", "ends"'),
        filing.replace('providing "ends"','providing "unknown"'),
        filing.replace('"ends" for "statement", "filing"','"ends" for "filing", "statement"'),
        filing.replace('if "termination filed"','if "effective"'),
        filing.replace('Complete "begins"','Complete "ends"'),
        filing.replace('  "statement still effective"','  "inactive"'),
    ]:
        path.write_text(invalid)
        cli("check",path,ok=False)

    base = Path("examples/mandate.book").read_text().split('\nReading ')[0]
    histories = list(product(range(4),repeat=3))
    days = ["Mon","Tue","Wed"]
    for limit in days:
        src = base.replace('through" for "order 31", "Wed"',f'through" for "order 31", "{limit}"')
        positive,negative = [],[]
        for index,history in enumerate(histories):
            src += f'\nReading "{index}"\n'
            active = False
            yes,no = [],[]
            for i,(day,events) in enumerate(zip(days,history)):
                for bit,kind in [(1,"begins"),(2,"ends")]:
                    if events & bit:
                        src += f'Yes "{kind}" for "order 31", "{day}"\n'
                        active = bit == 1
                if i <= days.index(limit):
                    (yes if active else no).append(("order 31",day))
            positive.append(yes)
            negative.append(no)
        path.write_text(src)
        result = cli("run",path)
        assert rows(result,"may sign") == positive
        assert rows(result,"needs new grant") == negative
print("History passed 64 event sequences at three coverage limits, three clients and eight rejection tests.")
