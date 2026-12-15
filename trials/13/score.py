"""Compare the unedited first traces against observations transcribed from KEY.md."""
import json
import sys

cases = [json.loads(line)["rows"] for line in sys.stdin]
assert list(map(len, cases)) == [1,1,1,2,2,1,5,1,3,4]
book, atlas, dictionary, debt, camera, violin, cello, archive, piano, loom = cases

def find(row, name):
    return [(label,*args) for label,result,*args in row["results"] if result == name]

def supports(rows, name):
    return [r["name"] for r in rows if find(r,name)]

old = "הדין הקודם חל על המתנה"
prior = "הדין הקודם חל על ההתחייבות"
start = "תחילת חוק המתנה"
repeal = "ביטול הספר השביעי של המג׳לה"
for row in (book+atlas+dictionary):
    for key in [start, repeal]:
        assert [e[1] for e in find(row,key)] == ["19681001"]
assert supports(book+atlas+dictionary,old) == ["הספר"]
assert supports(book+atlas+dictionary,prior) == ["האטלס"]
assert supports(book+atlas+dictionary,"דרישת הכתב לא התקיימה") == ["המילון"]
assert supports(book+atlas+dictionary,"נדרש מסמך בכתב") == ["המילון"]
print("1 · תחילה וביטול, שתי פעולות בדין הקודם, כתב נדרש למילון בלבד")

done = "המתנה הושלמה"
assert supports(debt,done) == ["מחילה ללא תמורה"]
assert find(debt[0],"נמצא אופן הקניה") == [("סעיף 1(ג) — ביצוע המחילה","חשבון הנגרייה")]
assert not supports(debt,"נדרש מסמך בכתב")
print("2 · מחילה ללא תמורה הושלמה. אין גמר מתנה בחלופת התמורה")

assert supports(camera,"חזקה שהמקבל הסכים") == ["לאחות בלבד"]
assert supports(camera,"חזקת ההסכמה נשללה") == ["גם לנותן"]
assert not supports(camera,done)
print("3 · הודעה לנותן שוללת את החזקה. המצלמה לא הוקנתה בשתי הגרסאות")

owner = "הבעלות עברה למקבל לפי סעיף 6"
assert supports(violin,owner) == ["יום ראשון"]
assert supports(cello,owner) == ["יום שלישי","יום חמישי"]
assert supports(cello,"דרך ההקניה כפופה לדין מיוחד") == ["דין מיוחד ללא ממצא"]
assert not find(cello[-1],done)
assert find(violin[0],"נמצא אופן הקניה") == [("סעיף 6 — הודעה","הכינור")]
assert find(cello[2],"נמצא אופן הקניה") == [("סעיף 6 — מסמך","הצ׳לו")]
print("4 · הודעה לכינור ומסמך לצ׳לו. היום הראשון בכל רצף מזוהה בהשוואה חיצונית. הדין המיוחד הושאר פתוח")

demand="רשאי לדרוש מהמקבל את קיום החיוב"
observed=find(archive[0],demand)
expected=[]
for duty,beneficiary in [("הצגה שנתית","בית הספר"),("איסור פיצול","הארכיון")]:
    for ground,who in [("הנותן","רינה"),("הזכאי",beneficiary),("היועץ","היועץ"),("בא כוחו","בא כוחו")]:
        expected.append(("סעיף 4 — "+ground,"האוסף",who,"העמותה",duty))
assert sorted(observed) == sorted(expected)
print("5 · שמונה התאמות מדויקות בין דורש לחיוב. שאלת ההשבה לאחר הפרה לא חושבה")

withdraw = "הנותן רשאי לחזור בו"
assert supports(piano,withdraw) == ["ויתור בעל פה"]
assert find(piano[0],withdraw) == [("סעיף 5(ב) — חזרה רגילה","הפסנתר","אמיר")]
print("6 · חזרה לפי סעיף 5(ב) רק בגרסה הראשונה")
assert supports(loom,withdraw) == ["בת","הרעה אצל הנותנת"]
assert find(loom[0],withdraw) == [("סעיף 5(ג) — כלפי בן משפחה","הנול","מיכל")]
assert find(loom[2],withdraw) == [("סעיף 5(ג) — הרעה כלכלית","הנול","מיכל")]
print("7 · חזרה בשתי חלופות מכוח עילות נפרדות בסעיף 5(ג)")
