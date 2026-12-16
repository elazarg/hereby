"""Translate the fictional cases into closed records, before opening the key."""
from pathlib import Path
from fixtures import record
import sys

def inputs():
    base = ["free","intent"]
    def case(item,giver,receiver,variants,**kw):
        return record([(label,base+other) for label,other in variants],item=item,giver=giver,
                      receiver=receiver,day=kw.pop("day","19700101"),**kw)
    for book,day,future in [("הספר","19680930",False),("האטלס","19680930",True),("המילון","19681001",True)]:
        yield "1"+book,case(book,"חנה","אורי",[(book,[] if future else ["accept","hand"])],
                          day=day,promise=future)
    yield "2",record([("מחילה ללא תמורה",base+["forgive","accept"]),
                      ("כנגד בניית ארון",["forgive","accept"])],
                     item="חשבון הנגרייה",giver="דן",receiver="תמר",day="19700101",kind=4)
    yield "3",case("המצלמה","יואב","נועה",[("לאחות בלבד",[]),("גם לנותן",["decline","timely"])])
    yield "4א",case("הכינור","יעל","עידו",[("יום ראשון",["accept","notice","possession"])])
    doc=["accept","notice","deed"]
    yield "4ב",case("הצ׳לו","יעל","עידו",[("יום ראשון",["accept","notice"]),
                        ("יום שני",["accept","notice"]),("יום שלישי",doc),
                        ("יום חמישי",doc+["hand"]),("דין מיוחד ללא ממצא",doc+["hand","special"])])
    a,b="הצגה שנתית","איסור פיצול"
    school,archive="בית הספר","הארכיון"
    yield "5",case("האוסף","רינה","העמותה",[("שני חיובים",
                ["hand","accept","condition",("do",a),("avoid",b),("benefit",a,school),
                 ("benefit",b,archive),("public",a),("public",b)])],duties=[a,b],
               parties=[school,archive,"גד"],officials=["היועץ","בא כוחו"])
    yield "6",case("הפסנתר","אמיר","רות",[("ויתור בעל פה",["writing"]),
             ("הסתמכות",["writing","reliance"]),("ויתור בכתב",["writing","waiver"])],promise=True)
    promise=["writing","reliance","waiver"]
    yield "7",case("הנול","מיכל","גל",[("בת",promise+["family","conduct"]),("שכנה",promise),
                  ("הרעה אצל הנותנת",promise+["decline_finance","justified"]),
                  ("הרעה אצל המקבל",promise)],promise=True)

if __name__ == "__main__":
    dest=Path(sys.argv[1])
    for i,(_,s) in enumerate(inputs()):
        (dest/f"case{i}.evidence").write_text(s)
