"""Build a self-contained reading copy from the CLI. Run from the project root."""
import argparse
from pathlib import Path
import json
import subprocess
import tempfile
from catalogue import catalogue

ASSETS = Path(__file__).resolve().parent
LAW = ASSETS.parent / ".lake/build/bin/law"
BOOKS = [
    ("sentencing", "Aiding an attempt", "examples/properties/sentencing.parts",
     "In this hypothetical example the attempt loses the statutory minimum under §27. "
     "Which minimum, if any, should §32(3) halve for the person who helped? Try a six-year minimum, then compare both readings."),
    ("survivorship", "Survivorship", "Lean", "Try “survived” and “the evidence establishes that” separately. This short book takes the findings as given. The expanded example also models death times."),
    ("quorum", "Quorum", "Lean", "Change an inclusive threshold to a strict one."),
    ("hearsay", "Hearsay", None, None),
    ("charges", "Land charges", "examples/parts/purchasers.parts",
     "The bank buys a legal estate for money. The tenant pays for an equitable interest. "
     "Change when the option was registered. The mortgage stays unregistered."),
    ("gift", "Gifts", None, None),
    ("preemption", "Conflicting duties", None, None),
    ("overtime", "Overtime", None, None),
    ("council", "Council majority", None, None),
    ("registry", "One registry slot", None, None),
    ("trustees", "Competing plans", None, None),
    ("grants", "Equal treatment", "examples/properties/grants.parts",
     "The charter allows exam results alone to matter. Turn off the award to Ada. With the residence preference still in force, which tests now pass? Suspension is a separate provision."),
    ("succession", "Succession to the crown", "examples/properties/family.parts",
     "John dies at time 1. Ari is his elder son, Ben his younger. Cy is Ari’s son. At time 2 Ari is dead and Ben and Cy are alive. Change who survived John or disable either ground."),
    ("inquiry", "Which register to ask", "books/inquiry.law",
     "A permit depends on clearance in the applicant’s home district. The other register can disagree. Try answering the clerk’s questions, then change the first answer."),
    ("review", "Independent review", "books/review.law",
     "A clerk may have copied an order incorrectly. Try changing who can consult the original and whether the office can depart from the entry. Each switch controls a labeled ground below."),
    ("typed", "Delivery charges", "examples/typed/delivery.law",
     "Inspect “owes” and its Hebrew form, then the sender and recipient. The minus sign measures elapsed days. The multiplication sign shows the unit of the charge."),
    ("ledger", "Ledger", "books/ledger.law", "The total counts every payable item, even when two amounts depend on the same finding."),
]


def run(*args):
    return subprocess.run(args, check=True, text=True, stdout=subprocess.PIPE).stdout


def write(folder, name, text):
    path = folder / name
    path.write_text(text, encoding="utf-8")
    return path


def occurrences(blocks, origins):
    """Check both readers can navigate every annotation exposed by this edition."""
    nodes = set()
    for block in blocks:
        if block["origin"] not in origins:
            raise ValueError("paragraph has no compact source")
        for piece in block["parts"]:
            if piece["node"]:
                nodes.add((piece["node"], piece["kind"], piece["code"], piece["target"], piece["slot"],
                           tuple(piece["mention"]["slots"]) if piece["mention"] else ()))
            elif piece["text"].strip(" (),.\n"):
                raise ValueError(f"unmapped text {piece['text']!r}")
    targets = set(origins) | {node for node, *_ in nodes}
    for node, kind, _, target, _, slots in nodes:
        if kind == "claim":
            parent = node.removesuffix(".claim")
            if parent not in targets or any(f"{parent}.{i}" not in targets for i in slots):
                raise ValueError(f"unbound claim at {node}")
        if target and target not in targets:
            raise ValueError(f"{node} has no definition for {target}")
    # An omitted role keeps its binding. The explicit negator and verb
    # together correspond to a single direct negative in another style.
    negated = {node[:-4]: code for node, kind, code, *_ in nodes
               if kind == "neg" and node.endswith(".not")}
    if not negated.keys() <= {node for node, *_ in nodes}:
        raise ValueError("negation without a predicate")
    return {(node, "role" if kind == "implicit" else kind, negated.get(node, code), target, slot, slots)
            for node, kind, code, target, slot, slots in nodes if not node.endswith(".not")}


def variants(doc, origins, language):
    """Keep one copy of each changed block for all checked combinations."""
    versions, blocks, seen = {}, [], {}
    expected = occurrences(doc["blocks"], origins)
    dictionary = dict(doc["dictionary"])
    for entry in dictionary.values():
        entry["file"] = str(Path(entry["file"]).resolve().relative_to(Path.cwd()))
    for keys, changes in doc["variants"]:
        page = doc["blocks"].copy()
        patches = []
        for index, block in changes:
            if block["origin"] != page[index]["origin"]:
                raise ValueError("style moved a paragraph")
            page[index] = block
            key = (index, json.dumps(block, sort_keys=True))
            if key not in seen:
                seen[key] = len(blocks)
                blocks.append(block)
            patches.append((index, seen[key]))
        if occurrences(page, origins) != expected:
            raise ValueError(f"wording changed a source occurrence in {language} for {keys}")
        nodes = {p["node"] for block in page for p in block["parts"]}
        for block in page:
            for p in block["parts"]:
                if p["antecedent"] and p["antecedent"] not in nodes:
                    raise ValueError("missing source for a shared subject")
                if change := p["change"]:
                    if any(k not in dictionary for k in change["keys"]) or not set(change["rules"]) <= set(keys):
                        raise ValueError(f"untraced wording rule in {language} at {p['node']}")
        versions[",".join(keys)] = patches
    if len(versions) != 8:
        raise ValueError("missing style check")
    return dict(versions=versions, blocks=blocks, dictionary=dictionary)


def references(doc):
    """Check predicate links against calls in Lean, independently of wording."""
    heads = {name: f"r{i}.head" for i, (name, _) in enumerate(doc["references"])}
    calls = {key: [] for key in heads.values()}
    for block in doc["blocks"]:
        if block["kind"] == "assume":
            continue
        key = block["origin"].split(".")[0] + ".head"
        for p in block["parts"]:
            if p["kind"] in ("input", "rule") and p["node"] != p["target"] and not p["mention"]:
                calls[key].append(p["target"])
    graph = {}
    for name, refs in doc["references"]:
        key = heads[name]
        targets = [heads.get(ref, "input." + ref) for ref in refs]
        if set(calls[key]) != set(targets):
            raise ValueError(f"unpaired references in {name}: {calls[key]} versus {targets}")
        graph[key] = dict(name=name, reads=targets)
    return graph


def edition(folder, name, path, *flags, terms=None):
    terms = terms or "views/" + name
    source = run(LAW, *flags, "source", path)
    audit = json.loads(run(LAW, *flags, "audit", path, "--json"))
    result = {"source": source, "styles": {}, "explore": json.loads(run(LAW, *flags, "explore", path)),
              "tables": {t["name"]: t for t in audit["tables"]},
              "rosters": {s["name"]: s for s in audit["rosters"]}}
    for lang in ("en", "he"):
        doc = json.loads(run(LAW, *flags, "inspect", path, lang, terms, "--styles"))
        origins, lines = zip(*doc["source"])
        graph = references(doc)
        for block in doc["blocks"]:
            for p in block["parts"]:
                if p["kind"] == "input" and not p["mention"]:
                    table = result["tables"].get(p["target"].removeprefix("input."))
                    if not table or table["policy"] not in ("closed", "open", "required"):
                        raise ValueError(f"{name}/{lang} has no evidence policy for {p['target']}")
        if graph != result.setdefault("references", graph):
            raise ValueError(f"reference graph changed in {lang}")
        result["styles"][lang] = variants(doc, origins, lang)
        if "\n".join(lines) + "\n" != source:
            raise ValueError("source locations disagree with the source printer")
        if lang == "en" and doc["concepts"]:
            result["concepts"] = doc["concepts"]
            result["path"] = str(path)
        if lang == "en" and doc["contracts"]:
            run(LAW, "verify", path)
        result["origins"] = origins
        result["signatures"] = dict(doc["signatures"])
        parts = {}
        for key, origin in doc["origins"]:
            parts.setdefault(key, []).append(origin)
        result["parts"] = {key: " · ".join(src) for key, src in parts.items()}
        result["records"] = sorted({s for _, s in doc["origins"] if s.startswith("record · ")})
        page = write(folder, lang, doc["page"])
        dictionary = "@" + str(path) if terms == "@" else terms
        back = run(LAW, "--prose", lang, dictionary, "source", page)
        if back != source:
            raise ValueError(f"{name} changed in {lang}")
        result[lang] = doc["blocks"]
    if occurrences(result["en"], origins) != occurrences(result["he"], origins):
        raise ValueError(f"unpaired occurrence in {name}")
    return result


def compare(folder, name, original):
    if name == "survivorship":
        lang, target = "he", "survived(wife, husband)"
        before, after = "‹אדם א› צעיר יותר מ־‹אדם ב›", "‹אדם ב› צעיר יותר מ־‹אדם א›"
        cases = [("Neither order established", False, False),
                 ("Wife’s survival established", True, False),
                 ("Husband’s survival established", False, True)]
    else:
        lang, target = "en", "quorate()"
        before, after = "is at least", "exceeds"
        cases = [(f"{n} members present", *[i < n for i in range(5)]) for n in range(6)]
    text = (folder / lang).read_text(encoding="utf-8")
    if text.count(before) != 1:
        raise ValueError("expected one editable phrase")
    path = write(folder, "edited", text.replace(before, after))
    edited = edition(folder, name, path, "--prose", lang, "views/" + name)
    editions = [original, edited]
    paths = [write(folder, str(i), e["source"]) for i, e in enumerate(editions)]
    diff = run(LAW, "distinguish", *paths, target).splitlines()[0]
    for path, e in zip(paths, editions):
        if name == "survivorship":
            e["answer"] = run(LAW, "ask", path, target).strip()
        e["rows"] = []
        for title, *bits in cases:
            values = dict(zip(["hers", "his"] if name == "survivorship" else list("abcde"), bits))
            lines = []
            for line in e["source"].splitlines():
                if line.startswith("vary "):
                    cell, finding = line[5:].split(" = ")
                    line = ("yes " if values[finding] else "no ") + cell
                lines.append(line)
            settled = write(folder, "settled", "\n".join(lines))
            result = run(LAW, "ask", settled, target).strip()
            if result not in {"always", "never"}:
                raise ValueError("expected a settled answer")
            e["rows"].append([title, result == "always"])
    return dict(editions=editions, diff=diff)


def build(folder, name, title, path, note):
    if name in {"council", "trustees", "registry"}:
        return decision(folder, name, title)
    if name in ALTERNATIVES:
        manifests, note, questions = ALTERNATIVES[name]
        return expanded(folder, name, title, None, manifests, [name], note, questions)
    if name in CONTEXTS:
        return contextual(folder, name, title)
    if path == "Lean":
        source = run("lake", "env", "lean", "--run", "views/Example.lean", name)
        path = write(folder, "lean.law", source)
        original = edition(folder, name, path)
        result = compare(folder, name, original)
        path = "Law/Examples/" + name.title() + ".lean"
    else:
        item = edition(folder, name, path, terms="@" if name in {"sentencing", "charges"} else None)
        if name == "sentencing":
            item["start"] = dict(relation="available", watch=["floor_reversal", "ceiling_reversal", "comparable"],
                initialReading="completed")
            item["annotation"] = dict(
                title="What is in the statute, and what is assumed?",
                summary="§27 excludes the completed offence’s mandatory penalty or minimum for an attempt. "
                        "§32(3) sets a floor of half the relevant minimum for assistance. "
                        "§34D supplies a default for extending rules to other forms of participation.",
                extracts=["סעיף 27 · הוראה שבה נקבע לעבירה עונש חובה או שנקבע לה עונש מזערי, לא תחול על נסיון לעבור אותה.",
                          "מתוך סעיף 32(3) · עונשו לא יפחת ממחצית העונש המזערי"],
                url="https://he.wikisource.org/wiki/חוק_העונשין#סעיף_27", citation="Penal Law · Hebrew text",
                scope="Both participants are assumed liable in comparable circumstances. The hypothetical record uses "
                      "ordinary finite terms, no special exceptions and positive whole years. The first year tested "
                      "need not be a legal minimum. The readings are hypotheses. The reversal tests compare the "
                      "least and greatest available terms only when both participants have an option.")
        if name == "charges":
            answers(item, path, [
                ("The option is void against the bank", "void_against(option,bank)"),
                ("The option is void against the tenant", "void_against(option,tenant)"),
                ("The mortgage is void against the bank", "void_against(mortgage,bank)"),
                ("The mortgage is void against the tenant", "void_against(mortgage,tenant)")],
                findings=[("early_entry", "The option was registered before completion")])
        if name == "ledger":
            answers(item, path, [("The total exceeds eight crowns", "over()"),
                                 ("Two crowns are payable for meals", "payable(meals,2)")],
                    findings=[("journey", "The journey took place")])
        if name == "grants":
            answers(item, path, [
                ("A difference is possible even with the same exam result and residence", "personal()"),
                ("The proposal violates the exam-only rule", "breach()"),
                ("The proposal is suspended", "suspended()"),
            ], [("Named award", "Award to Ada"), ("Residence", "Residence preference"),
                ("Suspension", "Suspend a defective proposal")])
        if name == "succession":
            answers(item, path, [
                ("John holds the crown at the founding", "king(John,0)"),
                ("Ari succeeds John at time 1", "king(Ari,1)"),
                ("Ben succeeds John at time 1", "king(Ben,1)"),
                ("Ben holds the crown at time 2", "king(Ben,2)"),
                ("Cy holds the crown at time 2", "king(Cy,2)"),
                ("Exactly one title is settled at time 2", "settled(2)"),
            ], [("Founding designation", "Designate John"), ("Succession", "Eldest living son succeeds")],
                findings=[("elder_survives", "Ari survives John")])
        if name == "typed":
            answers(item, path, [
                ("Ada owes Bo 10 crowns", "owes(Ada,Bo,Box,10)"),
                ("Ada owes Bo 15 crowns", "owes(Ada,Bo,Box,15)"),
                ("Bo owes Ada 15 crowns", "owes(Bo,Ada,Box,15)"),
            ], findings=[("later", "Delivered on day 4 instead of day 3")])
        if name == "inquiry":
            inquiry(item, path)
        if name == "review":
            answers(item, path, [
                ("A different officer can always issue the right order", "independent()"),
                ("The recorder can always issue the right order", "reliable(Dana,Dana)"),
                ("Two copies alone justify paying", "from_copy(pay)"),
            ], [("Independent access", "A different officer may consult the original"),
                ("Correction", "The office may correct the entry")])
        result = {"editions": [item]}
    return dict(id=name, title=title, path=path, note=note, **result)


# Each displayed answer is a query against an assembled book. The titles
# are questions about these examples, not claims about a legal standard.
DEFINITIONS = [
    ("lost", "Lost property", None, ["lost"], None,
     "Levi gave the police advance notice of a proposed sale of the watch. Change where he reported finding it. Then toggle the police demand. The sale question tests §6(b) alone. Reuven found Shimon’s key on Levi’s premises. Switch who demanded the key from Reuven, then change whether Levi received it. For §2, clear the low-value presumption and switch who returned the key to Shimon. Reuven made no police report. This tests his own acts and leaves discharge by others open. For the wallet, Levi returned it to Reuven alone. Try joint title with Shimon, the only person presumed to have given it up.",
     [("The duty under §2(a) applies to the watch", "finder_duty(לוי,שעון)"),
      ("Levi fulfilled that duty for the watch", "finder.met(לוי,שעון)"),
      ("Levi may hand the watch to the police", "may_hand_to_authority(לוי,שעון,IsraelPolice)"),
      ("Levi must hand the watch to the police", "must_hand_to_authority(לוי,שעון,IsraelPolice)"),
      ("Levi reported finding the watch to the police", "finder_reported(לוי,שעון,IsraelPolice)"),
      ("Levi reported finding the watch to the municipality", "finder_reported(לוי,שעון,Municipality)"),
      ("Levi meets the separate §6(b) conditions for the watch", "sale_notice_condition(לוי,שעון)"),
      ("The duty under §2(a) applies to the key", "finder_duty(ראובן,מפתח)"),
      ("Reuven personally fulfilled that duty for the key", "finder.met(ראובן,מפתח)"),
      ("The duty applies and Reuven has not performed it personally", "finder.unmet(ראובן,מפתח)"),
      ("Shimon received the key back", "owner_received(מפתח,שמעון)"),
      ("Reuven returned the key to Shimon", "returned_to(ראובן,מפתח,שמעון)"),
      ("Levi returned the key to Shimon", "returned_to(לוי,מפתח,שמעון)"),
      ("Reuven must tell Levi about the key", "must_notify_occupier(ראובן,מפתח,לוי)"),
      ("Levi is treated as finder of the key", "occupier_is_finder(מפתח,לוי)"),
      ("Reuven must hand the key to Levi under §3", "must_hand_to_occupier(ראובן,מפתח,לוי)"),
      ("Reuven must hand the key to Shimon under §3", "must_hand_to_occupier(ראובן,מפתח,שמעון)"),
      ("Reuven qualifies for the watch under §1", "owner(שעון,ראובן)"),
      ("Shimon qualifies for the watch under §1", "owner(שעון,שמעון)"),
      ("More than one person holds title to the watch", "co_owned(שעון)"),
      ("The watch has several owners under §1", "several_owners(שעון)"),
      ("The watch and key share at least one §1 owner", "common_owner(שעון,מפתח)"),
      ("The watch and wallet have exactly the same §1 owners", "same_owners(שעון,ארנק)"),
      ("For each wallet owner, Levi returned it to them or they are presumed to have given it up", "each_returned_or_presumed(ארנק)"),
      ("More than one person holds title to the wallet", "co_owned(ארנק)"),
      ("Levi returned the wallet to at least one §1 owner", "returned_to_any(לוי,ארנק)"),
      ("Levi returned the wallet to all §1 owners", "returned_to_all(לוי,ארנק)"),
      ("The duty applies to the wallet", "finder_duty(לוי,ארנק)"),
      ("Levi fulfilled that duty for the wallet", "finder.met(לוי,ארנק)"),
      ("That duty applies to the wallet and remains unmet", "finder.unmet(לוי,ארנק)")],
     [("toPolice", "Levi reported the watch to the police instead of the municipality"),
      ("timely", "The report about the watch was prompt"), ("demanded", "The police demanded the watch from Levi"),
      ("returned", "Reuven, the finder, returned the key instead of Levi"), ("abandoned", "Presume abandonment because the key has little value"),
      ("byOccupier", "Levi, the occupier, demanded the key instead of Shimon, its owner"),
      ("received", "Levi received the key"),
      ("joint", "Shimon also holds title to the wallet"),
      ("oneReturn", "Reading · return to one owner suffices"),
      ("onePresumption", "Reading · presumed abandonment by one owner suffices")]),
    ("contracts", "Withdrawing an offer or acceptance", None, ["contracts"], None,
     "The offer was already delivered. Compare two independent tests of withdrawal by notice. For the sale, the offeror’s withdrawal arrives just as acceptance is sent. The offeree’s withdrawal arrives with the acceptance. For the lease, the offeror’s withdrawal arrives earlier.",
     [("The offeror can withdraw the sale offer", "can_revoke(מכר)"),
      ("The offeree can withdraw acceptance of that offer", "can_retract(מכר)"),
      ("The offeror can withdraw the lease offer", "can_revoke(שכירות)")],
     [("fixed", "The offeror set a deadline to accept the lease")]),
    ("knesset", "Voting in the Knesset", None, ["knesset"], None,
     "Test the same hypothetical votes against the ordinary majority and the requirement for changing section 4. There are 61 votes in favour at the first reading and 62 at the third. At the second, one vote separates 60 from 61. This tests the numbers alone.",
     [("The second reading clears the ordinary threshold", "ordinary(שנייה)"),
      ("The second reading has a majority of all members", "majority(שנייה)"),
      ("All three readings meet the requirement for changing section 4", "amendment()")],
     [("in_favour", "In favour"), ("abstained", "Abstained")], "The disputed vote at the second reading"),
    ("agency", "Authority and ratification", None, ["agency"], None,
     "The agent compromised without express authority. Vary ratification and the third party’s response. The buyer acquired a right in good faith for value before any ratification. One dated event establishes ratification. The model assumes no further limits on the mandate.",
     [("The agent had authority to compromise", "scope(compromise)"),
      ("The third party has a choice under section 6(b)", "option(compromise)"),
      ("The compromise binds the principal", "bound(compromise)"),
      ("Ratification leaves the buyer’s acquired right intact", "protected(buyer,compromise)"),
      ("The urgent repair binds the principal", "bound(repair)")],
     [("ratify", "The principal ratified"), ("learned", "The third party learned of ratification"),
      ("decline", "The third party chose a remedy if available")]),
    ("survival", "Evidence of survival", "survivorship", ["survival", "alternative"],
     None,
     "A log says the husband died last. A letter disputes it. Try two illustrative proof standards on the same evidence. The open questions are when the wife died and whether the letter is admitted.",
     [("The wife died after the husband", "actually_survived(wife,husband)"),
      ("The evidence establishes the wife’s survival", "established(wife,husband)"),
      ("The law deems the wife to have survived", "survived(wife,husband)"),
      ("The claim that the husband survived is contested", "evidence.contested(HusbandLast)"),
      ("The evidence establishes the husband’s survival", "established(husband,wife)")]),
    ("responses", "Consent and time", "gift", ["gift", "deadline"], None,
     "Here each item identifies one donor and one donee. Noa learns of the ring at time 1 and the apartment at time 2. Compare a judgment of reasonableness with a hypothetical one-unit deadline.",
     [("Ari handed the ring to its intended recipient", "נמסר(טבעת)"),
      ("A reply about the ring at time 2 is in due time", "due(טבעת,2)"),
      ("A reply about the ring at time 3 is in due time", "due(טבעת,3)"),
      ("A reply about the apartment at time 3 is in due time", "due(דירה,3)"),
      ("The rejection reached the donor at time 2", "communicated(טבעת,reject,2)"),
      ("A timely rejection reached the donor", "דחה(טבעת)"),
      ("Noa expressly accepted", "expressed(Noa,טבעת)"),
      ("Noa is presumed to have accepted", "presumed(Noa,טבעת)")]),
    ("registration", "Time of registration", "charges", ["charges"], None,
     "The bank completes at time 2. The option was registered once. A simultaneous entry and a late entry have the same legal result in this book.",
     [("Time 2 precedes itself", "clock.before(2,2)"),
      ("Registration was simultaneous", "registered_at_completion(option)"),
      ("Registration came first", "registered_before_completion(option)"),
      ("These provisions leave the option intact against the bank", "binds(option,bank)")]),
    ("flight", "Evidence of a storm", None, ["flight"], None,
     "The crew reports a storm. This example treats proof of the storm as sufficient for the exception. Whether the storm happened is a separate question.",
     [("The storm occurred", "correct(Storm)"),
      ("The carrier established the exception", "extraordinary(F)"),
      ("The book awards the passenger 250 euros", "compensation(F,250)")]),
]


ALTERNATIVES = {
    "preemption": (
        ["generic", "brand"],
        "Whether the original label carries a stronger warning is open. Compare a conflict in the current record with the lack of a single action that works under both possible labels. Try changing the manufacturer.",
        [("Strengthening satisfies both duties", "lawful(strengthen)"),
         ("No action works in this record", "conflict()"),
         ("No single action works under both possible labels", "preempted()")]),
    "overtime": (
        ["readings", "broad", "drivers"],
        "Does “distribution” stand alone or describe what the packing is for? Compare a driver, a shipment packer and someone packing only for distribution. The last test requires exemption on every available reading. Then settle the disputed reading.",
        [("The driver is exempt", "exempt(driver)"),
         ("The ordinary rule protects the driver", "overtime(driver)"),
         ("The ordinary rule protects the distribution packer", "overtime(dispatch_packer)"),
         ("The shipment packer is protected by the every-reading test", "protected(packer)"),
         ("The driver is protected by the every-reading test", "protected(driver)"),
         ("The distribution packer is protected by that test", "protected(dispatch_packer)")]),
}


CONTEXTS = {
    "gift": (
        "gifts", ["parties", "delivery", "order"],
        "Ari proposes giving the ring to Noa or Dan. Dan rejects it. In this example the giver must hand the ring to the intended recipient. Try hiding a participant. In a separate promise of a scholarship, Noa’s conduct concerns Dan, a member of Ari’s family. The record judges that conduct disgraceful and sufficient to justify withdrawal.",
        [("A gift is completed", "completed"), ("Someone hands over the item", "handed_over")],
        [("Receiver", ["delivered.receiver"]), ("Sender", ["delivered.sender"]),
         ("Both participants", ["delivered.sender", "delivered.receiver"])]),
    "hearsay": (
        "hearings", ["hearings"],
        "The same warning is offered for two purposes at the first hearing and only one at the second. Only the first court admits it. There it is admissible for notice and barred as proof of defect. A timely request about the warning is made at exactly one hearing. Vary each of the court’s two acts independently.",
        [("An instruction is required", "instruct"), ("A statement is hearsay", "hearsay")],
        [("Hearing of the request", ["timely_request.hearing"])]),
}


def contextual(folder, name, title):
    manifest, tables, note, questions, omissions = CONTEXTS[name]
    path = f"examples/contexts/{manifest}.parts"
    terms = ",".join("views/" + table for table in tables)
    item = edition(folder, name, path, terms=terms + ",views/brief-" + manifest)
    if name == "gift":
        options = [("ari_to_noa", "Ari to Noa"), ("ari_to_dan", "Ari to Dan"), ("bo_to_noa", "Bo to Noa")]
        answers(item, path, [("Someone hands over the ring", "handed_over(טבעת)"),
                             ("The gift of the ring takes effect", "completed(טבעת)"),
                             ("Noa’s conduct was directed toward Ari", "כלפי_הנותן(Ari,Noa,ראשון)"),
                             ("Noa’s conduct was directed toward a member of Ari’s family", "כלפי_בן_משפחה(Ari,Noa,ראשון)"),
                             ("Ari may withdraw the scholarship promise", "רשאי_לחזור(Ari,Noa,מלגה)")], findings=options)
        item["choice"] = dict(title="Who hands over the ring?", options=[(caption, [key]) for key, caption in options])
    else:
        answers(item, path, [("The first hearing requires an instruction", "instruct(first,warning)"),
                             ("The second hearing requires an instruction", "instruct(second,warning)"),
                             ("The first court performed both acts", "proper_response(first,warning)"),
                             ("The first court fulfilled an applicable duty", "court.met(first,warning)"),
                             ("An applicable duty remains unmet at the first hearing", "court.unmet(first,warning)")],
                findings=[("at_first", "The request was made at the first hearing instead of the second"),
                          ("limited", "The first court restricted use to the proper scope"),
                          ("directed", "The first court instructed the jury accordingly")])
    return dict(id=name, title=title, path=path, note=note,
                audit=role_audit(path, questions, omissions), editions=[item])


def role_audit(path, questions, omissions):
    reports = [[json.loads(run(LAW, "forget", path, relation, *cols, "--json"))
                for _, cols in omissions] for _, relation in questions]
    return dict(questions=questions, omissions=omissions, reports=reports)


def answers(item, path, questions, switches=(), findings=()):
    item["answers"] = []
    item["switches"] = switches
    item["findings"] = findings
    item["grounds"] = {}
    labels = {p["code"]: p["node"] for b in item["en"] for p in b["parts"] if p["kind"] == "label"}

    def validate(tree):
        if isinstance(tree, bool):
            return
        if not any(tree.get(k) in dict(v) for k, v in [("finding", findings), ("provision", switches)]):
            raise ValueError(f"no control for {tree}")
        validate(tree["yes"])
        validate(tree["no"])

    flags = [arg for label, _ in switches for arg in ("--vary", label)]
    for question, target in questions:
        if flags or findings:
            result = json.loads(run(LAW, "why", path, target, *flags, "--json"))
            answer = result["condition"]
            validate(answer)
            validate(result["domain"])
            if result["domain"] != item.setdefault("domain", result["domain"]):
                raise ValueError("these controls require one common record domain")
            grounds = item["grounds"][target] = []
            for g in result["grounds"]:
                if g["condition"] is not False:
                    validate(g["condition"])
                    grounds.append(dict(node=labels[g["label"]], **g))
        else:
            answer = run(LAW, "ask", path, target).strip()
        relation = target.split("(")[0] + "("
        heads = {p["node"] for block in item["en"] for p in block["parts"]
                 if p["kind"] == "rule" and p["node"] == p["target"] and p["code"].startswith(relation)}
        if len(heads) != 1:
            raise ValueError(f"expected one definition for {target}")
        item["answers"].append([question, target, answer, heads.pop()])


def inquiry(item, path):
    reports = ["east", "west", "district"]
    item["plan"] = json.loads(run(LAW, "inquire", path, "correct", *reports, "--json"))
    item["plan"]["fixed"] = run(LAW, "reports", path, "correct", *reports).strip()
    item["plan"]["questions"] = {
        "district": ["Where does the applicant live?", "West", "East"],
        "east": ["What does the eastern register show?", "No clearance", "Cleared"],
        "west": ["What does the western register show?", "No clearance", "Cleared"],
    }
    item["plan"]["actions"] = {"correct(grant)": "Grant the permit", "correct(refuse)": "Refuse the permit"}
    answers(item, path, [
        ("The eastern extract will settle the decision", "request(East)"),
        ("The western extract will settle the decision", "request(West)"),
        ("The clerk can choose a register after the address report", "adaptive()"),
        ("The clerk can choose one register in advance", "fixed()"),
    ])


def amendment(original, proposed, questions):
    # Read conditions and grounds from the engine. The reader controls the
    # record. The summary covers all admissible settings of those controls.
    targets = {target for _, target in questions}
    rows = {}
    for relation in sorted({t.split("(")[0] for t in targets}):
        review = json.loads(run(LAW, "review", original["path"], proposed["path"], relation, "--json"))
        if review["gained"] or review["lost"] or review["added"] or review["removed"]:
            raise ValueError("paired controls require identical record and tuple domains")
        for row in review["results"]:
            if row["target"] in targets:
                rows[row["target"]] = row
    if targets != rows.keys():
        raise ValueError("incomplete amendment review")
    return dict(rows=rows, sameSource=original["source"] == proposed["source"])


def safeguards(path):
    contract = Path(path).parent / "exclusive.contract"
    checked = subprocess.run([LAW, "verify", path, contract], text=True, stdout=subprocess.PIPE)
    if checked.returncode not in (0, 2):
        checked.check_returncode()
    policy = json.loads(run(LAW, "reports", path, "disposition", "approval", "vote.passed", "--json"))
    return dict(exclusive=checked.returncode == 0, policy=policy)


def decision(folder, name, title):
    if name == "council":
        books = ("council", "participants", "council-half", "council-wording")
        labels = ("Original", "Ballots cast", "Accept ties", "Wording only")
        note = ("Ada backs the park, Cy abstains and Bo can object. The school vote is tied after a recusal. "
                "Each edit starts from the original strict majority of all eligible members.")
        questions = [("Park motion passes", "vote.passed(park)"), ("Bridge motion passes", "vote.passed(bridge)"),
                     ("School motion passes after a recusal", "vote.passed(school)"),
                     ("A motion passes with no eligible voters", "vote.passed(empty)")]
        findings = [("objection", "Bo votes against the park")]
        menus = []
    else:
        books, labels = ("trustees", "panels"), ("Common panel", "Separate panels")
        note = ("Each trustee can sign at most one plan. On separate panels Ada decides East, "
                "while Bo and Cy decide West. Can both plans win a strict majority?")
        questions = [("East is authorized", "vote.passed(East)"), ("West is authorized", "vote.passed(West)"),
                     ("Both plans are authorized", "double_authorization()")]
        menus = [(who, [(plan, who.lower() + plan) for plan in ("East", "West")],
                  "East" if who == "Ada" else "West") for who in ("Ada", "Bo", "Cy")]
        findings = [(key, label) for _, options, _ in menus for label, key in options]
        if name == "registry":
            books, labels = ("pair", "pair-half"), ("Strict majority", "Accept ties")
            note = ("Ada and Bo sit on both panels. Cy has no vote. Each trustee may sign at most one plan. "
                    "The registrar has to record every approval in a single slot.")
            questions.extend([("File East", "disposition(fileEast)"), ("File West", "disposition(fileWest)"),
                              ("Close without filing", "disposition(close)")])
            menus[-1] = ("Cy", menus[-1][1], "")
    slugs = {"council": ["", "ballots", "ties", "wording"],
             "registry": ["", "ties"], "trustees": ["", "panels"]}[name]
    editions = []
    for book in books:
        path = "examples/decision/" + book + ".parts"
        item = edition(folder, name, path, terms="@")
        answers(item, path, questions, findings=findings)
        item.update(path=path, menus=menus, remember=name)
        if name == "registry":
            item["safeguards"] = safeguards(path)
        if editions:
            item["amendment"] = amendment(editions[0], item, questions)
        editions.append(item)
    return dict(id=name, title=title, note=note, labels=labels, editions=editions, slugs=slugs)


def expanded(folder, name, title, base, manifests, tables, note, questions, findings=(), choice=None):
    editions = []
    for manifest in manifests:
        path = "examples/parts/" + manifest + ".parts"
        terms = ",".join("views/" + table for table in tables) if tables else "@"
        item = edition(folder, name, path, terms=terms)
        item["path"] = path
        answers(item, path, questions, findings=findings)
        if choice:
            item["choice"] = dict(title=choice, options=[(label, [key]) for key, label in findings])
        editions.append(item)
    labels = {"preemption": ["Generic maker", "Brand-name maker"], "overtime": ["Both readings", "Dairy reading", "Drivers’ reading"],
              "responses": ["Judgment", "One time unit"], "survival": ["Unopposed support", "Any support"]}
    slugs = {"overtime": ["", "dairy", "drivers"], "preemption": ["", "brand"],
             "responses": ["", "deadline"], "survival": ["", "any-support"]}
    book = dict(id=name, title=title, path=editions[0]["path"], note=note, base=base,
                labels=labels.get(name), slugs=slugs.get(name), editions=editions)
    if name == "lost":
        book["audit"] = role_audit(book["path"],
            [("The finder fulfilled the duty", "finder.met"),
             ("The owner received the item back", "owner_received"),
             ("Two items have the same owners", "same_owners"),
             ("Delivery to the occupier is required", "must_hand_to_occupier"),
             ("Delivery to the authority is required", "must_hand_to_authority")],
            [("Person holding title", ["title.person"]), ("Person handing it back", ["handover.sender"]),
             ("Requester", ["delivery_request.requester"]), ("Report recipient", ["reported.recipient"])])
    return book


def render_html(payload):
    template = Path("views/audit.html").read_text(encoding="utf-8")
    for token, file in [("INSPECTOR", "inspect.js"), ("STYLES", "styles.js"), ("REVIEW", "review.js"),
                        ("COLLECTION", "collection.js"), ("COLLECTION_CSS", "collection.css"),
                        ("READER", "reader.js"), ("READER_CSS", "reader.css"), ("QUERY", "query.js"),
                        ("TREE", "tree.js"), ("TREE_CSS", "tree.css"),
                        ("INTERVIEW", "interview.js"), ("INTERVIEW_CSS", "interview.css"),
                        ("PHRASING", "phrasing.js"), ("REFERENCE", "reference.js"),
                        ("BINDINGS", "bindings.js"), ("RELATIONSHIPS", "relationships.js"), ("LOCALES", "locales.js"),
                        ("OUTCOMES", "outcomes.js"), ("CIRCUIT", "circuit.js"),
                        ("READINGS", "readings.js"), ("EXPLORE", "explore.js"), ("EXPLORE_CSS", "explore.css")]:
        template = template.replace(f"/*{token}*/", Path("views", file).read_text(encoding="utf-8"))
    return template.replace("/*BOOKS*/[]", payload)


def payload_of(data):
    return json.dumps(data, ensure_ascii=False, separators=(",", ":")).replace("<", r"\u003c")


def standalone(path):
    """Render a caller's book with the assets and executable of this checkout."""
    template = (ASSETS / "standalone.html").read_text(encoding="utf-8")
    model = json.loads(run(LAW, "explore", path))
    source = run(LAW, "source", path)
    payload = payload_of(dict(title=path.name, model=model, source=source))
    for token, file in [("CIRCUIT", "circuit.js"), ("READINGS", "readings.js"), ("EXPLORE", "explore.js"), ("EXPLORE_CSS", "explore.css")]:
        template = template.replace(f"/*{token}*/", (ASSETS / file).read_text(encoding="utf-8"))
    return template.replace("/*BOOK*/{}", payload)


def link_readings(books):
    """Only pair fixed implementations that pass the native alignment check."""
    passages, issues = {}, {}
    for book in books:
        for index, edition in enumerate(book["editions"]):
            for topic in edition["explore"]["readings"]:
                issue = topic["issue"]
                passage = issue["passage"]
                for seen, obj in [(passages, passage), (issues, issue)]:
                    if seen.setdefault(obj["id"], obj) != obj:
                        raise ValueError(f"conflicting identity {obj['id']}")
                if len(topic["variants"]) != 1 or topic["variants"][0]["settings"]:
                    continue
                for j, other in enumerate(book["editions"][:index]):
                    candidate = next((t for t in other["explore"]["readings"]
                                      if t["issue"]["id"] == issue["id"]), None)
                    if not candidate or len(candidate["variants"]) != 1 or candidate["variants"][0]["settings"]:
                        continue
                    if topic["variants"][0]["id"] == candidate["variants"][0]["id"]:
                        continue
                    target = edition["answers"][0][1]
                    run(LAW, "readings", edition["path"], other["path"], "--on", target, "--issue", issue["id"])
                    topic.setdefault("partners", []).append(j)
                    candidate.setdefault("partners", []).append(index)


def collection():
    import interviews
    run("lake", "build", "Law.Examples.Survivorship", "Law.Examples.Quorum")
    with tempfile.TemporaryDirectory() as tmp:
        data = [build(Path(tmp), *book) for book in BOOKS]
        data.extend(expanded(Path(tmp), *example) for example in DEFINITIONS)
    link_readings(data)
    interviews.attach(data)
    # A shared identity on this page requires the same formal source everywhere.
    run(LAW, "concepts", *(e["path"] for b in data for e in b["editions"] if e.get("concepts")))
    return render_html(payload_of(catalogue(data)))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("book", nargs="?", type=Path, help="Explore just this book, with no vocabulary required")
    parser.add_argument("--out", type=Path)
    args = parser.parse_args()
    subprocess.run(["lake", "build", "law"], cwd=ASSETS.parent, check=True, stdout=subprocess.PIPE)
    page = standalone(args.book) if args.book else collection()
    out = args.out or Path(".lake/explore/index.html" if args.book else ".lake/audit/index.html")
    out.parent.mkdir(exist_ok=True, parents=True)
    out.write_text(page, encoding="utf-8")
    print(out)
