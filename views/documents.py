"""Editorial links from cited passages to relevant definitions, never word alignments.

A passage may provide context alone. Section titles select excerpts from the
case files, so a changed heading or missing definition fails the build.
"""
from pathlib import Path
import re
import json
import hashlib


# Each entry gives source language, running title, document title, and sections.
# A section has a heading prefix, printed number, caption and related definitions.
# An optional last field selects another source in a comparison of enactments.
DOCUMENTS = {
    "lost": ("he", "מדינת ישראל", "חוק השבת אבידה, תשל״ג–1973", [
        ("1. ", "1", None, "owner"),
        ("2. ", "2", None, "finder_duty qualifying_act may_hand_to_authority must_hand_to_authority"),
        ("3. ", "3", None, "must_notify_occupier must_hand_to_occupier occupier_is_finder"),
        ("6. ", "6", None, "sale_notice_condition"),
    ]),
    "contracts": ("he", "מדינת ישראל", "חוק החוזים (חלק כללי), תשל״ג–1973", [
        ("3. ", "3", None, "locked can_revoke"),
        ("10. ", "10", None, "can_retract"),
    ]),
    "knesset": ("he", "מדינת ישראל", "חוק־יסוד: הכנסת", [
        ("3. ", "3", None, "majority"),
        ("4. ", "4", None, "majority amendment"),
        ("25. ", "25", None, "ordinary"),
        ("46. ", "46", None, "amendment"),
    ]),
    "agency": ("he", "מדינת ישראל", "חוק השליחות, תשכ״ה–1965", [
        ("2. ", "2", None, "bound"),
        ("3. ", "3", None, "scope"),
        ("5. ", "5", None, "scope"),
        ("6. ", "6", None, "ratified protected option refused bound"),
        ("14. ", "14", None, "terminated"),
        ("15. ", "15", None, "may_rely_on_mandate option bound"),
    ]),
    "gift": ("he", "מדינת ישראל", "חוק המתנה, תשכ״ח–1968", [
        ("1. ", "1", None, ""),
        ("2. ", "2", None, "נגמרה"),
        ("3. ", "3", None, "הסכמה דחה due"),
        ("4. ", "4", None, ""),
        ("5. ", "5", None, "טעונה_מסמך תועדה מקיימת_דרישת_כתב ויתר_בכתב רשאי_לחזור_בו רשאי_לחזור"),
        ("6. ", "6", None, "הקניה נמסר"),
        ("7. ", "7", None, ""),
        ("8. ", "8", None, ""),
    ]),
    "survival": ("en", "England and Wales", "Law of Property Act 1925", [
        ("184 ", "184", None, "survived"),
    ]),
    "charges": ("en", "England and Wales", "Land Charges Act 1972", [
        ("4 ", "4", "Effect of land charges and protection of purchasers", "void_against binds"),
        ("17 ", "17", "Interpretation", ""),
    ]),
    "hearsay": ("en", "United States", "Federal Rules of Evidence", [
        ("Rule 105. ", "105", None, "instruct proper_response"),
        ("Rule 801. ", "801", "Definitions That Apply to This Article", "hearsay outside"),
        ("Rule 802. ", "802", None, "excluded"),
    ]),
    "flight": ("en", "European Union", "Regulation (EC) No 261/2004", [
        ("Regulation (EC) No 261/2004, Article 5", "5", "", "excused extraordinary"),
        ("Regulation (EC) No 261/2004, Article 6", "6", "", ""),
        ("Regulation (EC) No 261/2004, Article 7", "7", "", "bracket compensation may_reduce"),
        ("Joined Cases", "", "Sturgeon and Others · Operative part", "entitled"),
    ]),
    "writing": ("he", "מדינת ישראל", "חוק המתנה וחוק המקרקעין", [
        ("5. ", "5", "חוק המתנה · התחייבות לתת מתנה", "requires expresses form.present form.met common_record", "il-gift/SOURCE.md"),
        ("6. ", "6", "חוק המתנה · דרכי ההקניה", "instrument", "il-gift/SOURCE.md"),
        ("8. ", "8", None, "requires expresses form.records common_record"),
    ]),
    "overtime": ("en", "Maine · First Circuit", "O’Connor v. Oakhurst Dairy", [
        ("Exemption F,", "I", "Exemption F", "exempt overtime"),
        ("The two competing", "II", "The two competing readings", "exempt"),
        ("Ambiguity and", "III", "Ambiguity and liberal construction", "protected"),
        ("Holding and", "IV", "Holding and disposition", "overtime"),
    ]),
    "preemption": ("en", "United States", "Impossibility preemption", [
        ("U.S. Constitution", "I", "U.S. Constitution · Article VI, clause 2", "preempted"),
        ("Wyeth v. Levine: the", "II", "Wyeth v. Levine · Changes to the label", "federal"),
        ("PLIVA, Inc. v. Mensing: the", "III", "PLIVA v. Mensing · Duty of sameness", "federal"),
        ("PLIVA, Inc. v. Mensing: possible", "IV", "PLIVA v. Mensing · Action by others", "conflict"),
    ]),
}


# Refinements of the passage links above. Keys are actual ground labels.
# Neither definition order nor the spelling of a label supplies a citation.
# Several grounds can come from one paragraph, including two under 5(c).
GROUND_LINKS = {
    "gift": [
        ("5", "א", "5א דרישת מסמך בכתב"),
        ("5", "ב", "5ב טרם הסתמכות"),
        ("5", "ג", "5ג התנהגות מחפירה", "5ג הרעה ניכרת"),
    ],
    "writing": [
        ("5", "א", "Gift 5(a)"),
        ("5", "ב", "Gift 5(b) if withdrawal is waived"),
        ("8", "", "Land 8"),
    ],
    "lost": [
        ("2", "א", "2(a) Return or report", "2(a) Alternatives"),
        ("2", "ב", "2(b) Permission after notice", "2(b) Police demand"),
        ("6", "ב", "6(b) Advance notice and no demand"),
    ],
    "contracts": [
        ("3", "א", "3(a) Before acceptance is given"),
        ("3", "ב", "3(b) Irrevocable offer", "3(b) Fixed deadline"),
    ],
    "agency": [
        ("2", "", "2 Act of the agent"),
        ("5", "א", "5a Reasonably required", "5a Express authorization"),
        ("5", "ב", "5b Urgent action"),
        ("6", "א", "6(a) Right acquired before the ratification", "6a Ratification"),
        ("6", "ב", "6b Unaware of excess", "6b Choice exercised"),
        ("14", "א", "14a End of agency"),
        ("15", "א", "15a Agent unaware of the end"),
        ("15", "ב", "15b Agent knew of the end", "15b Treated as continuing"),
    ],
    "charges": [
        ("4", "5", "4.5 Purchaser of any interest"),
        ("4", "6", "4.6 Purchaser of a legal estate"),
    ],
    "penal": [
        ("27", "", "§27 · Principal"),
        ("32(3)", "", "§32(3) · Half the reference minimum"),
    ],
}

# A section number needs its enactment when one continuous reading
# combines several texts. Reuse these names across such collections.
WORKS = {
    "il-gift/SOURCE.md": {"he": "חוק המתנה", "en": "Gift Law"},
    "il-gift/SOURCE-land.md": {"he": "חוק המקרקעין", "en": "Land Law"},
}


def cite_rules(key, doc, edition):
    """Project stable source locations onto this edition's occurrence IDs."""
    sections = doc["sections"]
    specific = {}
    for number, part, *labels in GROUND_LINKS.get(key, []):
        [index] = [i for i, s in enumerate(sections) if s["number"] == number]
        for label in labels:
            if label in specific:
                raise ValueError(f"duplicate citation {key} / {label}")
            specific[label] = (index, part)

    def location(index, part=""):
        pin = {"section": index}
        if part:
            # A reference to (b) inside (c) must never count as (b).
            matches = [j for j, text in enumerate(sections[index]["paragraphs"])
                       if text.startswith(f"({part})")]
            if len(matches) != 1:
                raise ValueError(f"missing or ambiguous paragraph {key} {sections[index]['number']}({part})")
            pin["paragraph"] = matches[0]
            pin["part"] = {"he": part, "en": part.translate(str.maketrans("אבג", "abc"))}
            for lang, version in doc["translations"].items():
                line = version["sections"][index]["paragraphs"][pin["paragraph"]]
                if not line.startswith(f"({pin['part'][lang]})"):
                    raise ValueError(f"misaligned paragraph {key} {part} in {lang}")
        return pin

    pins, order = {}, {}
    for origin in edition["primary"]:
        name = edition["references"][origin + ".head"]["name"]
        links = [i for i, s in enumerate(sections) if name in s["links"]]
        clauses = [b for b in edition["en"] if b["origin"].startswith(origin + ".c")]
        places = []
        for block in clauses:
            label = block["parts"][0]["code"]
            if label in specific:
                index, part = specific.pop(label)
                if index not in links:
                    raise ValueError(f"unlinked source for {key} / {label}")
                places.append(location(index, part))
        if places:
            if len(places) != len(clauses):
                raise ValueError(f"partial ground citations for {key} / {name}")
            if all(p == places[0] for p in places):
                pins[origin] = places[:1]
            else:
                for block, place in zip(clauses, places, strict=True):
                    pins[block["origin"]] = [place]
        elif links:
            places = pins[origin] = [location(i) for i in links]
        if places:
            first = places[0]
            order[origin] = (first["section"], first.get("part", {}).get(doc["lang"], ""))
    if specific:
        raise ValueError(f"stale citations for {key}: {list(specific)}")
    edition["citations"] = pins
    # Preserve the author's order for mixed commentary and model-only rules.
    if len(order) == len(edition["primary"]):
        edition["primary"].sort(key=order.__getitem__)


def document(key, path, book):
    if key == "penal":
        # The supplied quotations cover only these two passages. Never
        # interpolate the remainder of §32 or the text of §34D from a rule.
        extracts = book["editions"][0]["annotation"]["extracts"]
        sections = [
            ("27", "ניסיון", [extracts[0].split(" · ")[1]], "principal_minimum below_minimum"),
            ("32(3)", "סיוע · קטע", [extracts[1].split(" · ")[1]], "reference_minimum below_minimum"),
        ]
        lang, jurisdiction, title = "he", "מדינת ישראל", "חוק העונשין"
        credit = ""
    else:
        lang, jurisdiction, title, selection = DOCUMENTS[key]
        md = (Path("cases") / path).read_text(encoding="utf-8")
        intro, *blocks = md.split("\n## ")
        credit = re.search(r"^- Reuse: (.*)", intro, re.M)[1] if key in {"charges", "survival", "flight"} else ""
        sections = []
        for prefix, number, caption, links, *other in selection:
            excerpts = blocks
            if other:
                [extra] = other
                excerpts = (Path("cases") / extra).read_text(encoding="utf-8").split("\n## ")[1:]
            [block] = [b for b in excerpts if b.startswith(prefix)]
            heading, body = block.split("\n", 1)
            if caption is None:
                caption = heading[len(prefix):]
            lines = [line for line in body.splitlines() if line.strip()]
            if key in {"overtime", "preemption"}:
                lines = [line[2:] for line in lines if line.startswith("> ")]
            if not caption:
                caption = lines.pop(0)
            sections.append((number, caption, lines, links))

    for number, caption, lines, links in sections:
        if not lines:
            raise ValueError(f"no text for {key} {number}")
        for edition in book["editions"]:
            names = {r["name"] for r in edition["explore"]["relations"]}
            if missing := set(links.split()) - names:
                raise ValueError(f"missing definitions for {key} {number}: {missing}")
    original = [dict(number=n, title=t, paragraphs=p, links=l.split()) for n, t, p, l in sections]
    if key != "penal":
        paths = [entry[4] if len(entry) > 4 else path for entry in selection]
        if len(set(paths)) > 1:
            for item, source in zip(original, paths, strict=True):
                item["work"] = WORKS[source]
    translations = {}
    digest = hashlib.sha256("\n".join(text for s in original for text in s["paragraphs"]).encode()).hexdigest()
    for file in sorted(Path("views/translations").glob(f"{key}.*.json")):
        target = file.stem.split(".")[1]
        draft = json.loads(file.read_text(encoding="utf-8"))
        if draft.get("source") != digest:
            raise ValueError(f"review {file} against source {digest}")
        aligned = []
        for item, (number, heading, paragraphs) in zip(original, draft["sections"], strict=True):
            if item["number"] != number or len(item["paragraphs"]) != len(paragraphs):
                raise ValueError(f"unaligned section {number} in {file}")
            aligned.append(dict(item, title=heading, paragraphs=paragraphs))
        translations[target] = dict(lang=target, title=draft["title"], jurisdiction=draft["jurisdiction"],
                                    sections=aligned)
    return dict(lang=lang, full=key == "gift", jurisdiction=jurisdiction, title=title,
                credit=credit, sections=original, translations=translations)
