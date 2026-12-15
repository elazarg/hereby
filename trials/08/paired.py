"""Generate pairs for the reviewer without printing the key."""
from pathlib import Path
import json

d = Path(__file__).resolve().parent
blocks = (d/"baseline.txt").read_text().strip().split("\n",1)[1].split("\n---\n")
drafts = {b.split("\t")[0]: b.split("\n",1)[1] for b in blocks}
def edited_keys():
    i = 0
    for rule in json.loads((d/"secret.json").read_text()):
        w, t, r = (rule[x] for x in ("who","time","receipts"))
        if w in ("Tal","Noa"):
            i += 1
            if i == 3:
                w = "Noa" if w == "Tal" else "Tal"
            if i == 4:
                r = "all" if r == "some" else "some"
        else:
            w = "Tal"
        yield " ".join([w,t,r])
if __name__ == "__main__":
    print((d/"source.md").read_text().strip())
    print("\n## Printed drafts\n")
    print("Each numbered draft is a separate rule under the same assumptions. In a draft, "
          "one assignment satisfying every condition in a block is sufficient. An instruction "
          "to keep the earliest receipt applies before testing the conditions. Only required "
          "findings have to hold. A declaration of a finding alone puts no condition on it.")
    for n, key in enumerate(edited_keys(),1):
        print(f"\n### Draft {n}\n\n```text\n{drafts[key]}\n```")
