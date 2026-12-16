"""Independent truth tables for the routes, including absence of unintended reasons."""
from itertools import product
import json, sys
from fixtures import promise, violin, example

for path,fn in [("promise",promise),("violin",violin)]:
    assert fn()==(example/(path+".evidence")).read_text()
raw=[json.loads(line) for line in sys.stdin]
old,tr,agree,ordinary,grounds,*kinds = [x['rows'] for x in raw]
def bits(n):
    return product([False,True], repeat=n)
def grounds_for(row,key):
    return sorted(label for label,result,*_ in row["results"] if key == result)
def yes(row,key):
    return bool(grounds_for(row,key))

assert len(old)==2 and len(kinds)==5
for row in old:
    assert {h[1] for h in row["results"]}=={"תחילת חוק המתנה","ביטול הספר השביעי של המג׳לה","הפעולה קדמה לתחילת החוק"}
complete = "המתנה הושלמה"
for row,(hand,doc,has,notice,special,external) in zip(tr,bits(6),strict=True):
    routes = []
    if special:
        if external: routes.append("ממצא מכוח הדין המיוחד")
    else:
        if hand: routes.append("סעיף 6 — מסירה")
        if doc: routes.append("סעיף 6 — מסמך")
        if has and notice: routes.append("סעיף 6 — הודעה")
    assert grounds_for(row,"נמצא אופן הקניה")==sorted(routes)
    assert yes(row,complete)==bool(routes)
    assert yes(row,"הבעלות עברה למקבל לפי סעיף 6")==bool(routes and not special)
for row,(accepted,declined,timely) in zip(agree,bits(3),strict=True):
    assert yes(row,"חזקה שהמקבל הסכים")== (not (declined and timely))
    assert yes(row,complete)== (accepted or not (declined and timely))
withdraw = "הנותן רשאי לחזור בו"
for row,(writing,fulfilled,waiver,relied) in zip(ordinary,bits(4),strict=True):
    assert yes(row,withdraw)==(writing and not any([fulfilled,waiver,relied]))
    assert yes(row,"דרישת הכתב לא התקיימה")!=writing
    assert not yes(row,complete)
for row,(person,family,first,second,bad,just) in zip(grounds,bits(6),strict=True):
    labels = ["סעיף 5(ג) — "+title for flag,title in [
        (person and first,"כלפי הנותן"), (family and second,"כלפי בן משפחה"),
        (bad and just,"הרעה כלכלית")] if flag]
    assert grounds_for(row,withdraw)==sorted(labels)
for k,rows in enumerate(kinds):
    assert [yes(row,complete) for row in rows]==[True,False,True]
    assert [yes(row,"הבעלות עברה למקבל לפי סעיף 6") for row in rows]==[k<3,False,k<3]
    assert not any(yes(row,"חיוב המקבל") for row in rows)
print(sum(len(x["rows"]) for x in raw), "גרסאות עברו את בדיקות התחולה, ההקניה, ההסכמה, החזרה והתנאי")
