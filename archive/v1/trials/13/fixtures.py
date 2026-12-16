"""Encode stipulated facts. All conclusions, including the date test, live in the ruleset."""
from pathlib import Path
import re
from datetime import date

here = Path(__file__).resolve().parent
example = here.parents[1] / "examples/il/gift"
rules = (example / "gift.ruleset").read_text()
kinds = ["מקרקעין", "מיטלטלין", "זכות", "ויתור על זכות כלפי המקבל", "מחילת חיוב של המקבל"]
facts = {
    "free": "ההענקה ללא תמורה",
    "intent": "הנותן התכוון לתת מתנה",
    "accept": "הסכמת המקבל בעת ההקניה הוכחה בנפרד",
    "learn": "נודע למקבל על המתנה",
    "decline": "המקבל הודיע לנותן על דחייה",
    "timely": "משך הזמן בין הידיעה להודעה סביר בנסיבות הפעולה",
    "condition": "נקבע תנאי",
    "suspended": "התנאי מעכב כעת את ההקניה",
    "do": "הוטל חיוב לעשות מעשה בדבר המתנה",
    "avoid": "הוטל חיוב להימנע ממעשה בדבר המתנה",
    "benefit": "החיוב נקבע לזכות אדם",
    "public": "יש עניין לציבור",
    "writing": "ההתחייבות נערכה במסמך בכתב",
    "fulfilled": "ההתחייבות כבר קוימה",
    "reliance": "המקבל שינה את מצבו בהסתמך על ההתחייבות",
    "waiver": "הנותן ויתר בכתב על רשות החזרה",
    "kin": "האדם האחר נמנה עם בני המשפחה",
    "mistreat": "המקבל התנהג באופן מחפיר כלפי הנפגע",
    "warrants": "ההתנהגות כלפי הנפגע מצדיקה חזרה",
    "decline_finance": "חלה הרעה ניכרת במצבו הכלכלי של הנותן",
    "justified": "ההרעה מצדיקה את החזרה",
    "hand": "הנכס נמסר למקבל",
    "deed": "נמסר למקבל מסמך המזכה אותו בקבלת הנכס",
    "possession": "הנכס כבר ברשות המקבל",
    "notice": "הנותן הודיע למקבל על המתנה",
    "special": "יש הוראות מיוחדות בדין אחר לעניין ההקניה",
    "external": "ההקניה הושלמה לפי הדין המיוחד",
    "renounce": "הנותן ויתר על זכותו כלפי המקבל",
    "forgive": "הנותן מחל על חיוב המקבל כלפיו",
}
assert [v for k,v in facts.items() if k != "kin"] == re.findall('^  ממצא משתנה "([^"]+)"', rules, re.M)

def names(xs):
    return ', '.join(f'"{x}"' for x in xs)

def fact(label, *args, yes=True):
    return ('מתקיים' if yes else 'אינו מתקיים') + f' "{label}" לגבי ' + names(args)

def record(readings, *, item="הכינור", giver="נועה", receiver="עידו", day="20260501",
           kind=1, promise=False, duties=(), parties=(), officials=(), explicit=(), dates=()):
    """One act per record. Each reading lists all positives for the varying findings.
    A tuple specifies a relation with extra roles. An explicit finding also records negatives."""
    # Unpack the original trial's shorthand without changing its sealed cases.
    relative = "הבת"
    old_targets = {"family": ("mistreat",relative), "conduct": ("warrants",relative),
                   "donor": ("mistreat",giver), "donor_justified": ("warrants",giver)}
    relatives = [relative] if any("family" in es or "conduct" in es for _,es in readings) else []
    people = list(dict.fromkeys([giver,receiver,*parties,*officials,*relatives]))
    # Representative days for the original camera case and consent truth table.
    start, end = day[:4]+"0601", day[:4]+"0602"
    defaults = {"decline": (end,), "timely": (start,end)}
    legacy = any(k in entries for _,entries in readings for k in defaults)
    days = sorted({"19681001",day,*dates,*(defaults["timely"] if legacy else ())})
    domains = [("פעולות",[item]), ("אנשים",people), ("חיובים",duties or ["אין חיוב בתיק"]),
               ("סוגי הענקה",kinds), ("תאריכים", days)]
    lines=["נתונים"]+[f'תחום "{k}" כולל {names(vs)}' for k,vs in domains]
    lines += [f'בזמן {date.fromisoformat(d).toordinal()} בתחום "תאריכים" מציבים את "{d}"' for d in days]
    offices = ["היועץ המשפטי לממשלה","בא כוח היועץ המשפטי לממשלה"]
    for name in offices + [facts["kin"]] + re.findall('^  ממצא (?:קבוע|משתנה) "([^"]+)"', rules, re.M):
        if name not in [facts[k] for k in explicit]:
            lines.append(f'רשימה מלאה עבור "{name}"')
    lines += [fact("מועד הפעולה", item, day),fact("זהות הנותן",item,giver),
              fact("זהות המקבל",item,receiver),fact("סוג ההענקה",item,kinds[kind]),
              fact("הוסכם על התחייבות לעתיד",item,yes=promise)]
    for key,person in zip(offices,officials):
        lines.append(fact(key,person))
    for title, entries in readings:
        lines.extend(["",f'גרסה "{title}"'])
        if legacy:
            lines.append(fact(facts["learn"],item,start))
        if "family" in entries or "conduct" in entries:
            lines.append(fact(facts["kin"],giver,relative))
        for entry in entries:
            if isinstance(entry,str):
                entry = old_targets.get(entry,entry)
            if isinstance(entry,tuple) and entry[0] == "kin":
                lines.append(fact(facts["kin"],*entry[1:]))
                continue
            k,*extra = (entry,*defaults.get(entry,())) if isinstance(entry,str) else entry
            lines.append(fact(facts[k],item,*extra))
        for k in explicit:
            if k not in entries:
                lines.append(fact(facts[k],item,yes=False))
    return "\n".join(lines)+"\n"

def promise():
    base = ["free","intent","writing","reliance","waiver","decline_finance"]
    return record([("ההרעה מצדיקה חזרה",base+["justified"]),
                   ("ההרעה אינה מצדיקה חזרה",base)],promise=True,item="הפסנתר",explicit=["justified"])

def violin():
    duty="נגינה בקונצרט למען ילדי השכונה"
    base=["free","intent","possession","notice",("do",duty),("benefit",duty,"המתנ״ס")]
    return record([("יש עניין לציבור",base+[("public",duty)]),("אין עניין לציבור",base)],
                  duties=[duty], parties=["המתנ״ס"], officials=["היועצת","בא כוחה"])

if __name__ == "__main__":
    for name,contents in [("promise",promise()),("violin",violin())]:
        (example/(name+".evidence")).write_text(contents)
