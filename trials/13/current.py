"""Post-review corpus. The old gift and the old promise are expressly stipulated in case 1."""
from cases import inputs
from fixtures import fact, record
from pathlib import Path
from itertools import product
import sys

transition = "הפעולה סווגה כמתנה או כהתחייבות לתת מתנה לצורך הוראת המעבר"

def revised():
    for name,data in inputs():
        if name in ("1הספר","1האטלס"):
            data = data.replace("\n\nגרסה ", "\n"+fact(transition,name[1:])+"\n\nגרסה ")
        yield name,data

def cube(keys):
    for i,flags in enumerate(product([False,True],repeat=len(keys))):
        yield str(i),["free","intent"]+[k for k,b in zip(keys,flags) if b]

def controls():
    yield "old", record([("עסקה בתמורה",["hand"]),("הצעה בלבד",["intent","free"])],day="19680930")
    yield "transfer", record(list(cube(["hand","deed","possession","notice","special","external"])))
    yield "consent", record([(n,fs+["hand"]) for n,fs in cube(["accept","decline","timely"])])
    yield "ordinary", record(list(cube(["writing","fulfilled","waiver","reliance"])),promise=True)
    blocked = ["writing","waiver","reliance"]
    yield "grounds", record([(n,fs+blocked) for n,fs in cube(["donor","family","donor_justified","conduct","decline_finance","justified"])],promise=True)
    for i in range(5):
        action = ["hand","hand","hand","renounce","forgive"][i]
        yield "kind"+str(i),record([("ללא תנאי",["free","intent",action]),
            ("תנאי מעכב",["free","intent",action,"condition","suspended"]),
            ("תנאי שהתקיים",["free","intent",action,"condition"])],kind=i)

if __name__ == "__main__":
    target=Path(sys.argv[1])
    for i,(_,data) in enumerate(revised()):
        (target/f"case{i}.evidence").write_text(data)
    for i,(_,data) in enumerate(controls()):
        (target/f"control{i}.evidence").write_text(data)
