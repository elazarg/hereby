"""Compile the document without loading any case or asking any question."""
import json
import os
from pathlib import Path
import re
import subprocess
from tempfile import TemporaryDirectory

from provisions import HERE, index, source

ROOT = HERE.parents[1]
LAW = ROOT / ".lake/build/bin/law"

# The prose round trip checks an elaborated book. Bind each missing sort to
# a singleton for type checking only. No values are printed, no facts are
# supplied, and these shapes must never be used to evaluate the law.
RETURNS = "poll.Line poll.State poll.V poll.Attendance Seats Electors"
OPENING = RETURNS + " Years EarlierTerm Minute"
BILLS = "Votes Day Bill Person StateRule"
SHAPES = {
    "electors": RETURNS + " Moment Place Elector Paper VoteDay",
    "assembly": "Year Month Ordinal Minute State Date Cutoff Version",
    "states": "State",
    "service": "Amount",
    "offices": "Votes",
    "civil": "State Dollars",
    "process": "State",
    "impeachment": OPENING + " Count",
    "chambers": "Days Count",
    "review": BILLS + " Measure Months",
    "handover": OPENING + " " + BILLS + " Measure Months",
    "removal": OPENING + " " + BILLS + " Measure Months Count",
    "opening": OPENING,
    "presidency": OPENING,
    "congress": "Person State Years",
    "dispute": OPENING + " Votes Elapsed",
    "legislation": BILLS,
    "supremacy": BILLS + " Matter Version Jurisdiction Instrument Date",
    "amendment": "Votes State Date",
    "prohibition": "State Date Cutoff",
    "treason": "Act Witness",
    "union": "Founder State",
    "voting": "Election Age",
}


def project(name):
    with TemporaryDirectory() as temp:
        folder = Path(temp)
        manifest = folder / "project.parts"
        domains = []
        for sort in SHAPES[name].split():
            symbol = "0"
            if sort in {"Bill", "StateRule", "Measure", "poll.State", "EarlierTerm", "State", "Founder", "Election", "Person", "Witness", "Act"}:
                symbol = "member"
            elif sort == "Place":
                symbol = "District"
            elif sort == "poll.Line":
                symbol = "not_voting"
            domains.append(f"type {sort} = {symbol}")
        (folder / "sorts.law").write_text("\n".join(domains) + "\n")
        path = os.path.relpath(HERE / (name + ".parts"), folder)
        manifest.write_text(f"include {path}\nrecord sorts.law\n")
        data = json.loads(subprocess.check_output([LAW, "inspect", manifest, "en", "@"], cwd=ROOT))

    # Preserve the renderer's links. Only the structural wording leaves here.
    lines = dict(data["source"])
    origins = dict(data["origins"])
    if any(k.startswith("fact.") for k in lines):
        raise ValueError(f"{name} contains a record")
    names = {k: v.split("(")[0].removeprefix("define ") for k, v in lines.items()
             if re.fullmatch("r[0-9]+", k)}
    targets = {k + ".head": v for k, v in names.items()}
    targets.update((k, k[6:]) for k in lines if k.startswith("input."))

    def entry(key):
        layer, file = origins[key].split(" · ", 1)
        if layer != "library":
            file = Path(file).name
        return dict(origin=f"{layer} · {file}", code=[lines[key]], blocks=[])

    entries = {v: entry(k) for k, v in names.items()}
    entries.update((v, entry(k)) for k, v in targets.items() if k.startswith("input."))
    assumptions = []
    for block in data["blocks"]:
        key = block["origin"]
        if block["kind"] == "assume":
            rule = entry(key)
            assumptions.append(rule)
        else:
            rule = entries[names[key.split(".")[0]]]
            if block["kind"] == "clause":
                rule["code"].append(lines[key])
        parts = []
        for p in block["parts"]:
            link = targets.get(p["target"], "") if block["kind"] != "heading" else ""
            text = p["text"].replace("‹", "").replace("›", "")
            parts.append([text, p["kind"], link, p["code"]])
        rule["blocks"].append(dict(kind=block["kind"], parts=parts))
    # Only actual legal vocabularies. Never publish the type-checking rosters.
    domains = [line for key, line in lines.items() if key.startswith("type.")
               and not origins[key].startswith("record · ")]
    return dict(entries=entries, assumptions=assumptions, domains=domains)


# Different institutions can use the same name with different signatures.
# Keep each provision in its own assembly and link through its own definitions.
ORIGINS = {
    "contingency": "electors",
    "sitting": "chambers", "powers": "review", "limits": "review",
    "presentment": "handover", "priority": "handover",
    "qualifications": "opening", "election": "opening", "succession": "presidency", "ratification": "prohibition", "liquor": "prohibition",
}
# Editorial links between assemblies that explicitly supply these inputs.
# A matching name in another assembly alone is insufficient.
SUPPLIERS = [
    *((context, "final_count", "electors", "Check the count against individual ballots")
      for context in ("opening", "presidency", "impeachment", "dispute", "handover", "removal")),
    ("handover", "left_office", "removal", "Derive departure from impeachment and conviction"),
    ("presidency", "left_office", "impeachment", "Derive departure from impeachment and conviction"),
    ("review", "exercising", "handover", "Derive authority from the presidential succession rules"),
    ("presidency", "two_thirds_unable", "dispute", "Check both chambers’ votes on inability"),
]
# Additional entry points, including the two sides of a contested reading.
ALSO = {
    "I.4.2": "ordinary_due annual_minimum",
    "A.XX.2": "revised_day ordinary_due due_day annual_minimum",
    "A.XX.5": "change_reached",
    "I.7.2": "approved_by veto_by",
    "VI.2": "supremacy:displaced supremacy:displaces_any",
    "A.XXII.2": "mode inoperative",
    "A.XX.6": "mode inoperative",
    "A.XIX": "review:enforcement_power",
    "II.2.1": "clemency",
    "I.9.8": "offices:benefit_violation",
    "A.XIV.3": "disability_removed",
    "II.2.2": "appointment_clears",
    "I.6.2": "incompatible",
    "A.I": "speech_violation",
    "A.XVII": "chambers:election_writ chambers:temporary_appointment",
    "A.VII": "review_violation",
    "A.XIV.1": "national_citizen state_citizen process_violation",
    "A.VI": "missing_right",
    "A.V": "grand_exception jeopardy_objection compulsion_violation civil:process_violation civil:taking_violation",
    "A.IV": "intrusion_violation",
    "III.2.3": "venue_met",
    "II.3": "convening_power",
    "I.6.1": "arrest_exception speech_protection",
    "II.4": "left_office vacancy president_now",
    "I.3.6": "trial_ready concurrence",
    "A.XVI": "apportionment_bar",
    "I.10.2": "proceeds_violation",
    "I.8.12": "army_limit",
    "I.8.1": "uniformity_bar",
    "II.1.2": "electors:filled",
    "II.1.4": "timely_ballot",
    "A.XII": "electors:distinct_papers electors:home_test electors:agrees electors:ballot_checks certified poll.president poll.vice_president",
    "A.XX.4": "may_provide",
    "A.XX.3": "succeeds_at_start needs_statutory_rule",
    "A.XXV.4": "within_four_days timely_decision decision_due",
    "A.XVIII.3": "mode inoperative", "A.XXI.3": "mode inoperative",
    "A.XXIV.1": "tax_violation",
    "V": "proposed must_call three_fourths",
}


def edition():
    sections = {}
    books = {name: project(name) for name in SHAPES}
    for context, prop, other, label in SUPPLIERS:
        item = books[context]["entries"][prop]
        if item["blocks"] or not books[other]["entries"][prop]["blocks"]:
            raise ValueError(("expected an input and its definition", context, prop, other))
        item["suppliedBy"] = dict(book=other, label=label)
    for key, (point, grade, file, signature) in index().items():
        assembly = {"V": "amendment", "A.XXV.4": "dispute"}.get(key, ORIGINS.get(file, file))
        groups = {}
        if file:
            primary = signature.split("(")[0]
            if not books[assembly]["entries"][primary]["origin"].endswith(file + ".law"):
                raise ValueError((key, primary, file))
            for ref in [primary, *ALSO.get(key, "").split()]:
                owner, _, name = ref.rpartition(":")
                context = owner or assembly
                if not books[context]["entries"][name]["blocks"]:
                    raise ValueError((key, context, name))
                groups.setdefault(context, []).append(name)
        sections[key] = dict(point=point, grade=grade, url=source(key), groups=groups)
    if ALSO.keys() - sections.keys():
        raise ValueError("Additional rules must refer to indexed provisions")
    return dict(sections=sections, books=books)


if __name__ == "__main__":
    data = edition()
    print(len(data["sections"]), "provisions,", len(data["books"]), "projections checked")
