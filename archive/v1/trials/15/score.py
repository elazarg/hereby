"""Compare exact projections, including duplicate counts. Run from repository root."""
import hashlib, json, random, subprocess, sys, tempfile
from pathlib import Path
from generate import draw

here = Path(__file__).parent

def names(xs):
    return ", ".join(f'"{x}"' for x in xs)

def encode(case):
    events = case["events"]
    lines = ["Evidence"]
    for key,values in [("assets","xy"),("people","ABC"),("instructions",[e[0] for e in events]),
                       ("units",range(7)),("times","rqp")]:
        lines.append(f'Domain "{key}" contains '+names(values))
    for i,t in enumerate("pqr"):
        lines.append(f'At {i} in "times" place "{t}"')
    for key in ["issued","opening units","move","authorized"]:
        lines.append(f'Complete "{key}"')
    for asset,counts in case["opening"].items():
        lines.append(f'Yes "issued" for "{asset}", "6"')
        for who,n in zip("ABC",counts,strict=True):
            if n:
                lines.append('Yes "opening units" for '+names([asset,who,n]))
    lines += ['Yes "move" for '+names(e[:-1]) for e in events]
    lines += ["",'Reading "one"']
    lines += [f'Yes "authorized" for "{e[0]}"' for e in events if e[-1]]
    return "\n".join(lines)+"\n"

def score(lean,cases):
    with tempfile.TemporaryDirectory() as tmp:
        paths = [Path(tmp)/str(i) for i in range(len(cases))]
        for path,case in zip(paths,cases,strict=True):
            path.write_text(encode(case))
        out = subprocess.check_output([lean,"--run",here/"Run.lean",*paths],text=True)
    failures = []
    for i,(case,line) in enumerate(zip(cases,out.splitlines(),strict=True)):
        actual = json.loads(line)
        expected = dict(balances=case["balances"],accepted=[[k] for k in case["accepted"]],
                        rejected=[[k] for k in case["rejected"]])
        if set(actual)!=set(expected) or any(sorted(actual[k])!=sorted(expected[k]) for k in expected):
            failures.append(i)
            if len(failures)==1:
                print("First mismatch",i,actual,expected)
    print(f"{len(cases)-len(failures)}/{len(cases)} histories matched exactly. Failed indices {failures}")
    print(sum(len(c["balances"]) for c in cases),"balances and",
          sum(len(c["events"]) for c in cases),"instructions tested.")
    if failures:
        raise SystemExit(1)

if __name__ == "__main__":
    if sys.argv[2:] == ["--dev"]:
        r = random.Random(17)
        cases = [draw(r) for _ in range(4)]
    else:
        raw = (here/"heldout.json").read_bytes()
        assert hashlib.sha256(raw).hexdigest() == (here/"sealed.sha256").read_text().split()[0]
        cases = json.loads(raw)["cases"]
        assert len(cases)==80
    score(sys.argv[1],cases)
