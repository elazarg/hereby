"""Reading order, questions and citations for the bilingual collection."""

from pathlib import Path
from documents import cite_rules, document
# Keep a short title for navigation. Each question points to a specific
# comparison the reader can make. A missing source denotes a fictional book.
# Region is independent of both the language and the source citation.
REGIONS = {
    "il": ("Israel · ישראל", {"gift", "writing", "penal", "lost", "agency", "contracts", "knesset"}),
    "us": ("United States", {"overtime", "preemption", "hearsay"}),
    "ew": ("England and Wales", {"charges", "survival"}),
    "eu": ("European Union", {"flight"}),
    "examples": ("Illustrative books", {None}),
}

# The editor can put an imported rule on the page or put a local
# calculation in Definitions. Both stay inspectable and queryable.
# The word choices and every condition still come from the projection.
GIFT_DEFINITIONS = {name: "definition" for name in
                    ("תועדה", "ויתר_בכתב", "מקיימת_דרישת_כתב", "רשאי_לחזור")}
PLACEMENT = {
    "gift": GIFT_DEFINITIONS,
    "responses": GIFT_DEFINITIONS,
    "writing": {"expresses": "definition", "common_record": "definition"},
    "filing": {"duty.met": "main", "duty.unmet": "main"},
    "agency": {"ratified": "definition"},
}

SOURCES = {
    "lost": ("Israel · Lost Property Law §§1–3, 6(b)", "il-lost/SOURCE.md"),
    "agency": ("Israel · Agency Law §§2–3, 5–6, 14–15", "il-agency/SOURCE.md"),
    "contracts": ("Israel · Contracts (General Part) Law §§3, 10", "il-contracts/SOURCE.md"),
    "knesset": ("Israel · Basic Law: The Knesset §§3–4, 25, 46", "il-knesset/SOURCE.md"),
    "penal": ("Israel · Penal Law §§27, 32, 34D", "https://www.btl.gov.il/Laws1/00_0080_000000.pdf#page=7"),
    "overtime": ("Maine · O’Connor v. Oakhurst Dairy", "me-overtime/SOURCE.md"),
    "preemption": ("United States · Wyeth and PLIVA", "us-preemption/SOURCE.md"),
    "gift": ("Israel · Gift Law §§2–3, 5–6", "il-gift/SOURCE.md"),
    "writing": ("Israel · Gift Law §§5–6 and Land Law §8", "il-gift/SOURCE-land.md"),
    "charges": ("England and Wales · Land Charges Act §4", "uk-land-charges/SOURCE.md"),
    "survival": ("England and Wales · Law of Property Act §184", "survivorship/SOURCE-lpa.md"),
    "hearsay": ("United States · Evidence Rules 105, 801–802", "us-hearsay/SOURCE.md"),
    "flight": ("EU · Regulation 261/2004", "eu-flight/SOURCE.md"),
}

# A noun names the second argument given the first. The renderer also
# requires the appropriate exact-one assumption and a safe clause shape.
NOUNS = {
    "responses": {
        "donor": {"en": "the donor of $1", "he": "הנותן של $1",
                  "short": {"en": "the donor", "he": "הנותן"}},
        "recipient": {"en": "the intended recipient of $1", "he": "המקבל המיועד של $1",
                      "short": {"en": "the intended recipient", "he": "המקבל המיועד"}},
    },
    "survival": {
        "died": {"en": "the time of death of $1", "he": "מועד הפטירה של $1"},
    },
}

TOPICS = {
    "interpretation": ("Interpretation", [
        ("drive", "רשות לנהוג ברכב", "Does an exemption from registration also remove the ownership condition?", None),
        ("sentencing", "סיוע לניסיון", "Can the helper face a higher minimum sentence than the person who tried to commit the offence?", "penal"),
        ("overtime", "שעות נוספות", "Does “distribution” name an activity or a reason for packing?", "overtime"),
        ("preemption", "חובות סותרות", "Can a manufacturer comply with two duties whatever another party does?", "preemption"),
    ]),
    "evidence": ("Evidence and proof", [
        ("inspection", "תשלומים בעד ביקורת", "Must the examiner who visited the site also sign the report?", None),
        ("survivorship", "חזקת הישרדות", "Who is deemed to have survived when the order of deaths is unknown?", "survival"),
        ("survival", "הוכחת סדר הפטירות", "Does a disputed letter change what the evidence establishes?", "survival"),
        ("hearsay", "עדות שמיעה", "Can one statement be admitted for one purpose and barred for another?", "hearsay"),
        ("flight", "ראיות לסערה", "Does a crew report establish an exception to flight compensation?", "flight"),
    ]),
    "time": ("Transactions and time", [
        ("contracts", "חזרה מן ההצעה ומן הקיבול", "What if a withdrawal arrives at exactly the same time as the other notice?", "contracts"),
        ("lost", "השבת אבידה", "Whose return counts, who received notice and who can demand delivery?", "lost"),
        ("gift", "מתנות", "Can we leave out the recipient and still tell whether a gift took effect?", "gift"),
        ("writing", "דרישת הכתב במתנה ובמקרקעין", "Both writing requirements are met. Does one document meet both?", "writing"),
        ("responses", "הסכמה וזמן סביר", "When does a rejection reach the donor in time?", "gift"),
        ("charges", "שעבודי מקרקעין", "Can a charge be void against one purchaser and survive a challenge by another?", "charges"),
        ("registration", "מועד הרישום", "Does registration at the moment of completion count as early enough?", "charges"),
    ]),
    "voting": ("Voting and authority", [
        ("filing", "הגשה בשם אדם אחר", "Can Ada submit a document and still owe a filing while Bo owes nothing more?", None),
        ("knesset", "הרוב הדרוש בכנסת", "Can 60 votes in favour and 58 against suffice for one decision but not another?", "knesset"),
        ("agency", "היקף השליחות ואישור בדיעבד", "Can a third party still withdraw after the principal ratifies the act?", "agency"),
        ("quorum", "מניין חוקי", "Can changing “at least” to “more than” leave every vote unchanged?", None),
        ("council", "רוב במועצה", "Which motions change if abstentions stop counting or ties pass?", None),
        ("trustees", "תוכניות מתחרות", "Can two competing plans both win a majority?", None),
        ("registry", "מקום אחד במרשם", "What can the registrar do if two plans win but only one can be filed?", None),
    ]),
    "review": ("Power and review", [
        ("grants", "שוויון במתן מענקים", "Does a grant depend on someone’s name or residence despite the charter?", None),
        ("succession", "ירושת הכתר", "Who inherits when the king’s eldest son dies before him?", None),
        ("review", "ביקורת עצמאית", "Can a second officer correct an error without the original record?", None),
        ("inquiry", "בחירת המרשם", "Which question should the clerk ask first to avoid an unnecessary search?", None),
    ]),
    "amounts": ("Amounts and units", [
        ("typed", "דמי משלוח", "Who owes whom, and how does the delivery date change the charge?", None),
        ("ledger", "פנקס החשבונות", "Do two equal bills count twice when both depend on the same journey?", None),
    ]),
}


def catalogue(books):
    remaining = {b["id"]: b for b in books}
    if len(remaining) != len(books):
        raise ValueError("duplicate example")
    result = []
    for topic, (title, entries) in TOPICS.items():
        for name, hebrew, question, source in entries:
            book = remaining.pop(name)
            book.update(topic=topic, section=title, hebrew=hebrew, question=question)
            [(region, label)] = [(k, label) for k, (label, keys) in REGIONS.items() if source in keys]
            book.update(region=region, regionName=label)
            book["titles"] = {"en": book["title"], "he": hebrew}
            book["nouns"] = NOUNS.get(name, {})
            if source:
                cite, path = SOURCES[source]
                book["document"] = document(source, path, book)
                if not path.startswith("https://"):
                    if not (Path("cases") / path).is_file():
                        raise ValueError(f"missing excerpt {path}")
                    path = "https://github.com/formal-law/hereby/blob/main/cases/" + path
                book.update(cite=cite, url=path)
            book["language"] = book.get("document", {}).get("lang", "en")
            for edition in book["editions"]:
                # A composed book can consist solely of a library result
                # and its implementation. Publish the root in that case.
                heads = [b["origin"] for b in edition["en"] if b["kind"] == "heading"]
                kinds = {key: edition["parts"].get(key, "book").split(" · ")[0] for key in heads}
                main = [key for key in heads if kinds[key] == "book"]
                if not main:
                    calls = {p["target"] for b in edition["en"] for p in b["parts"]
                             if p["kind"] == "rule" and p["node"] != p["target"]}
                    main = [key for key in heads if key + ".head" not in calls] or heads
                if name in PLACEMENT:
                    by_name = {edition["references"][key + ".head"]["name"]: key for key in heads}
                    chosen = set(main)
                    for relation, where in PLACEMENT[name].items():
                        if where not in ("main", "definition") or relation not in by_name:
                            raise ValueError(f"invalid placement for {name} / {relation}")
                        (chosen.add if where == "main" else chosen.discard)(by_name[relation])
                    main = [key for key in heads if key in chosen]
                    if not main:
                        raise ValueError(f"no main text for {name}")
                edition["primary"] = main
                if source:
                    cite_rules(source, book["document"], edition)
                if book["language"] not in edition["styles"]:
                    raise ValueError(f"no original-language model for {name}")
            n = len(book["editions"])
            if n > 1:
                slugs = book.get("slugs") or ["", "amendment"]
                if len(slugs) != n or slugs[0] or len(set(slugs)) != n:
                    raise ValueError(f"bad edition links for {name}")
                book["slugs"] = slugs
            result.append(book)
    if remaining:
        raise ValueError(f"uncatalogued books {list(remaining)}")
    return result
