"""Transcribe the author's cards into complete candidate attributes and choice fields.
No priority, date comparison, answer or consequence is computed here."""
from pathlib import Path
import re
import sys

d = Path(__file__).parent
items = re.findall(r"(?m)^([1-9])\. (.+)$", (d/"CHECKLIST.md").read_text())
assert len(items) == 9

def quoted(values):
    return ", ".join(f'"{v}"' for v in values)

def evidence(card):
    atoms, choices, fixed = [], [], []
    if card != "Blank watch.":
        for part in re.findall(r"\{[^}]+\}|[^\s]+", card):
            row = part.strip("{}").split(" | ")
            atoms.extend(row)
            (fixed if len(row)==1 else choices).append(row)
    assert len(atoms) == len(set(atoms))
    lines = ['Domain "entries" contains '+quoted(atoms or ["unused"]), (d/"clock.txt").read_text().rstrip()]
    if not atoms:
        lines.append('At 0 in "entries" place "unused"')
    def fact(pred,*args):
        lines.append(f'Yes "{pred}" for '+quoted(args))
    for e in atoms:
        m = re.fullmatch(r"(?:([ab]):([KV]))?([AB])([xy])([0-9])", e)
        label,owner,quay,channel,t = m.groups()
        lines.append(f'At {t} in "entries" place "{e}"')
        if label:
            assert t in "01234567"
            for q in ("priority","silent priority"):
                fact("inspect",e,q,"open","close")
            fact("sent at",e,quay)
            fact("uses",e,channel)
            fact("sent in minute",e,t)
            fact("labelled",e,label)
            fact("sent by",e,owner)
            fact("flare at",e,quay)
        else:
            fact("white flash at",e,quay,channel)
    for [e] in fixed:
        fact("present",e)
    for i, alternatives in enumerate(choices,1):
        lines.extend([f'Field "mark {i}" fills "entry" in "present"',
                      '  choose one of '+quoted(alternatives)])
    return "\n".join(lines)+"\n"

if __name__ == "__main__":
    out = Path(sys.argv[1])
    for idx,card in items:
        (out/(idx+".fields")).write_text(evidence(card))
