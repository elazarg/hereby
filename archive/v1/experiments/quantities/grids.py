"""Replay two stress grids from the depth study with raw quantities."""
import itertools
import json
from pathlib import Path
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "depth"))
import contrasts


def ballots():
    path, target, worlds, _ = contrasts.ballot()
    source = contrasts.edit(contrasts.template(path),
        ('  "half" from "votes"\n', ''),
        ('  varying "received" for "poll", "candidate", "count"',
         '  varying "received" for "poll", "candidate", "count" with one "count"'),
        ('''    under "Absolute majority" for some "count", "half"
      if "received" and "half" has value "50" and "half" is less than "count"''',
         '''    under "Absolute majority" for some "count"
      if "received" and 2 × "count" exceeds total "count" over "candidate" in "received"'''))
    return source, target, worlds


def charges():
    path, target, worlds, _ = contrasts.charges()
    label = '"lawful charges equal two thirds of value"'
    amounts = ", ".join(f'"{i}"' for i in range(25))
    source = contrasts.edit(contrasts.template(path),
        ('\n\nFindings', '\n  "fee" from "credits"\n  "value" from "credits"\n\nFindings'),
        (f'  varying {label} for "finder", "item"',
         '  varying "assessed" for "finder", "item", "fee"\n  varying "valued" for "item", "value"'),
        ('In each reading\n', f'''In each reading
  {label} for "finder", "item"
    under "Exact ratio" for some "fee", "value"
      if "assessed" and "valued" and 3 × "fee" = 2 × "value"
'''),
        ('Evidence\n', f'Evidence\nDomain "credits" contains {amounts}\n'),
        (f'Complete {label}', 'Complete "assessed"\nComplete "valued"'))
    cases = [(pair, result, facts + [contrasts.fact("assessed", "Asha", "tea", pair[1]),
                                   contrasts.fact("valued", "tea", pair[0])])
             for pair, result, _, facts in worlds]
    return source, target, cases


def relay():
    source = (HERE / "relay.book").read_text().split("\n\nReading ")[0]
    cases = []
    for a, b, locks, overrides in itertools.product(range(2, 5), range(2, 5), range(4), range(4)):
        facts = [contrasts.fact("stored", "Mira", cell, 4) for cell in "AB"]
        for i, amount in enumerate((a, b)):
            facts.append(contrasts.fact("stored", "Sol", "AB"[i], amount))
            for name, bits in [("locked", locks), ("override", overrides)]:
                if bits & (1 << i):
                    facts.append(contrasts.fact(name, "Sol", "AB"[i]))
        # Independent target. No individual cell can pay the cost plus reserve.
        ok = locks & ~overrides == 0 and (a, b) != (2, 2)
        cases.append(((a, b, locks, overrides), ok, facts))
    return source, ["jump allowed", "Sol"], cases


def check():
    jobs = [ballots(), charges(), relay()]
    with tempfile.TemporaryDirectory() as tmp:
        paths = []
        for i, (source, _, worlds) in enumerate(jobs):
            path = Path(tmp) / f"{i}.book"
            readings = ["\n".join([f'Reading "{n}"', *facts]) for n, (_, _, facts) in enumerate(worlds)]
            path.write_text("\n\n".join([source, *readings]) + "\n")
            paths.append(path)
        run = subprocess.run(["lean", "--run", contrasts.CORPUS / "Run.lean", *paths],
                             text=True, stdout=subprocess.PIPE)
        if run.returncode:
            raise RuntimeError(run.stdout[-1200:])
    for (_, target, worlds), line in zip(jobs, run.stdout.splitlines(), strict=True):
        result = json.loads(line)
        if "error" in result or result["recovery"] is not None or len(result["rows"]) != len(worlds):
            raise ValueError((target, result.get("error"), result.get("recovery")))
        for i, (case, expected, _) in enumerate(worlds):
            actual = any(h[1:] == target for h in result["rows"][str(i)])
            if actual != expected:
                raise ValueError((target, case, expected, actual))
        print(f"{target[0]} · {len(worlds)} scenarios, {sum(w[1] for w in worlds)} supported, all matched")


if __name__ == "__main__":
    check()
