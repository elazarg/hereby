"""Case descriptions are editorial. The panel combines three CLI verdicts.

Each menu is a finite table. Candidate keys are stable profile assignments
or explicitly named controls. Cases retain their source book and settings.
"""
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from experiments.judgments import questions, wallet


def text(en, he):
    return {"en": en, "he": he}


def menu(name, title, note, question, candidates, cases):
    """Never rely on dictionary order to line up two rosters or questions."""
    entries = []
    for key, (heading, reason) in candidates.items():
        if key == wallet.PANEL:
            identity = {"control": "majority", "voters": list(map(dict, wallet.VOTERS))}
        elif isinstance(key, str):
            identity = {"control": key}
        else:
            identity = {"profile": dict(key)}
        entries.append(dict(identity, name=heading, reason=reason))
    items = []
    for path, target, settings, prompt, column in cases:
        if column.keys() != candidates.keys() or any(type(x) is not bool for x in column.values()):
            raise ValueError(f"{name} has mismatched candidates or missing verdicts")
        items.append(dict(book=path, target=target, facts=settings, prompt=prompt,
                          answers=[column[key] for key in candidates]))
    return dict(id=name, title=title, note=note, question=question, candidates=entries, cases=items)


def wallet_prompt(facts):
    if facts.keys() != {"third", "returnR", "returnS", "presumeR", "presumeS"}:
        raise ValueError("wallet case wording needs review for these findings")
    people = text("Reuven, Shimon and Yehuda", "לראובן, לשמעון וליהודה") if facts["third"] else text(
        "Reuven and Shimon", "לראובן ולשמעון")
    receipted = [p for p in "RS" if facts["return" + p]]
    presumed = [p for p in "RS" if facts["presume" + p]]
    names = {"R": text("Reuven", "ראובן"), "S": text("Shimon", "שמעון")}
    if len(receipted) > 1:
        raise ValueError("the case wording assumes a single recipient")
    if receipted:
        person = names[receipted[0]]
        action = text(f"Levi handed the wallet only to {person['en']}.",
                      f"לוי מסר את הארנק רק ל{person['he']}.")
    else:
        action = text("Levi handed the wallet to nobody.", "לוי לא מסר את הארנק לאיש.")
    if not presumed:
        belief = text("There is no basis to presume that any owner gave up the wallet.",
                      "אין יסוד להניח שמי מהבעלים התייאש מהארנק.")
    elif len(presumed) == 1:
        person = names[presumed[0]]
        belief = text(f"Only {person['en']} is presumed to have given up the wallet because of its low value.",
                      f"בשל ערכו המועט של הארנק, יש להניח שרק {person['he']} התייאש ממנו.")
    else:
        belief = text("Only Reuven and Shimon are presumed to have given up the wallet because of its low value.",
                      "בשל ערכו המועט של הארנק, יש להניח שרק ראובן ושמעון התייאשו ממנו.")
    return [text(f"Levi found and took a wallet belonging to {people['en']}. He did not notify the police.",
                 f"לוי מצא ארנק השייך {people['he']}, נטל אותו ולא הודיע למשטרה."),
            action, belief]


def lost():
    candidates = {}
    cases = []
    pair = []
    for third in (False, True):
        path = "experiments/judgments/" + ("third.parts" if third else "wallet.parts")
        rows, _ = wallet.trial(third)
        for facts, column in rows:
            settings = {k: v for k, v in facts.items() if k != "third"}
            case = (path, wallet.QUESTION, settings, wallet_prompt(facts), column)
            cases.append(case)
            if not third:
                pair.append(case)
    for profile in cases[0][-1]:
        if isinstance(profile, str):
            continue
        selections = dict(profile)
        if selections.keys() != {"return", "presumption"} or not set(selections.values()) <= {"one", "all"}:
            raise ValueError("wallet explanations need review for this profile")
        one = selections["return"] == "one"
        any_owner = selections["presumption"] == "one"
        title = text(("Return to one" if one else "Return to all") + " · " +
                     ("presumption for one" if any_owner else "presumption for all"),
                     ("השבה לאחד" if one else "השבה לכולם") + " · " +
                     ("ייאוש של אחד" if any_owner else "ייאוש של כולם"))
        reason = text(
            ("Delivery to one owner suffices. " if one else "Delivery to every owner is required. ") +
            ("The exception applies if any owner is presumed to have given up the wallet." if any_owner else
             "The exception applies only if every owner is presumed to have given up the wallet."),
            ("די במסירה לבעלים אחד. " if one else "נדרשת מסירה לכל הבעלים. ") +
            ("די בהנחה שאחד הבעלים התייאש כדי לפטור את המוצא." if any_owner else
             "הפטור חל רק אם יש להניח שכל הבעלים התייאשו."))
        candidates[profile] = (title, reason)
    question = text("Does Levi still have an unfulfilled duty to return the wallet or report the find?",
                    "האם חלה על לוי חובת השבה או דיווח שהוא טרם קיים?")
    # The roster is selected by the book path, never by a finding.
    small = [(p, q, f, prompt, {k: col[k] for k in candidates})
             for p, q, f, prompt, col in pair]
    main = menu("readings", text("Four readings", "ארבע פרשנויות"),
                text("Two owners. Answer no if there was no duty or Levi already fulfilled it.",
                     "שני בעלים. אם לוי היה פטור או שכבר קיים את חובתו, התשובה היא לא."),
                question, candidates, small)
    candidates[wallet.PERSON] = (
        text("Each owner separately", "בחינה נפרדת לכל בעלים"),
        text("For each owner, check for either a return or a presumption. A modeling alternative.",
             "לגבי כל אחד מהבעלים בודקים אם הארנק הושב לו או אם יש להניח שהתייאש. זו חלופה לבדיקת המודל."))
    candidates[wallet.TALLY] = (
        text("Double counting", "ספירה כפולה"),
        text("A deliberate error adds returns and presumptions. One owner can count twice.",
             "שגיאה מכוונת. חיבור מספר ההשבות למספר חזקות הייאוש עלול לספור אותו אדם פעמיים."))
    candidates[wallet.PANEL] = (
        text("A vote on the outcome", "הצבעה על התוצאה"),
        text("A simulated panel uses each reading except one/one once and decides by majority.",
             "הרכב מדומה מכריע ברוב קולות. כל אחת משלוש הפרשנויות מלבד השבה לאחד וייאוש של אחד מקבלת קול אחד."))
    challenge = menu("challenge", text("Seven alternatives", "שבע חלופות"),
                     text("Two or three owners. The alternatives include a deliberate error and a voting procedure.",
                          "שניים או שלושה בעלים. החלופות כוללות גם שגיאה מכוונת והליך הצבעה."),
                     question, candidates, cases)
    return [main, challenge]


def overtime(edition):
    book = edition["path"]
    candidates = {
        (("distribution", "dairy"),): (
            text("Distribution stands alone", "הפצה כפעילות עצמאית"),
            text("The dairy reads the last two activities as packing for shipment, and distribution.",
                 "לפי עמדת המחלבה, שתי הפעילויות האחרונות הן אריזה לצורך משלוח, והפצה.")),
        (("distribution", "drivers"),): (
            text("Two purposes for packing", "שתי מטרות לאריזה"),
            text("The drivers read shipment and distribution as two purposes for packing.",
                 "לפי עמדת הנהגים, משלוח והפצה הם שתי מטרות של פעולת האריזה.")),
    }
    activities = {
        "distribution": text("A driver’s only activity is distributing the goods.",
                             "הנהג עוסק אך ורק בהפצת המוצרים."),
        "packing_for_distribution": text("A worker only packs the goods for distribution and does no distributing.",
                                         "עובד אורז את המוצרים לצורך הפצה בלבד ואינו מפיץ אותם בעצמו."),
        "packing_for_shipment": text("A worker only packs the goods for shipment.",
                                     "עובד אורז את המוצרים לצורך משלוח בלבד."),
    }
    given = [p for p in edition["explore"]["params"] if p["kind"] == "fixed" and p["initial"]]
    if not any(p["name"] == "perishable" for p in given):
        raise ValueError("overtime case wording assumes perishable goods")
    cases = []
    for worker in ("driver", "dispatch_packer", "packer"):
        [activity] = [p["args"][1] for p in given if p["name"] == "does" and p["args"][0] == worker]
        target = f"exempt({worker})"
        [(facts, column)], _ = questions.experiments(ROOT / book, target, [])
        if facts:
            raise ValueError("overtime case wording assumes fixed activities")
        prompt = [text("The goods are perishable.", "המוצרים מתכלים."), activities[activity]]
        cases.append((book, target, facts, prompt, column))
    return [menu("readings", text("Two readings", "שתי פרשנויות"),
                 text("Consider the words “packing for shipment or distribution” in the excerpt.",
                      "בקטע שבמחלוקת מופיעות המילים “packing for shipment or distribution”."),
                 text("Does this provision exempt the employer from paying this worker overtime?",
                      "האם לפי סעיף זה המעסיק פטור מלשלם לעובד גמול שעות נוספות?"), candidates, cases)]


def attach(books):
    by_id = {book["id"]: book for book in books}
    by_id["lost"]["editions"][0]["interviews"] = lost()
    edition = by_id["overtime"]["editions"][0]
    edition["interviews"] = overtime(edition)
