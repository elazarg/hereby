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
OPENING = "poll.Line poll.State poll.V poll.Attendance Seats Electors Years EarlierTerm Minute"
SHAPES = {
    "opening": OPENING, "presidency": OPENING,
    "congress": "Person State Years",
    "dispute": OPENING + " Votes Elapsed",
    "legislation": "Votes Day",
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
            if sort in {"poll.State", "EarlierTerm", "State", "Founder", "Election", "Person", "Witness", "Act"}:
                symbol = "member"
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
    return dict(entries=entries, assumptions=assumptions)


# Different institutions can use the same name with different signatures.
# Keep each provision in its own assembly and link through its own definitions.
ORIGINS = {
    "congress": "congress",
    "presentment": "legislation", "priority": "legislation",
    "election": "opening", "opening": "opening", "succession": "presidency",
    "ratification": "prohibition", "treason": "treason", "union": "union", "voting": "voting",
}
# Additional entry points, including the two sides of a contested reading.
ALSO = {
    "A.XII": "poll.president poll.vice_president",
    "A.XX.3": "succeeds_at_start needs_statutory_rule",
    "A.XXV.4": "within_four_days timely_decision decision_due",
    "A.XVIII.3": "mode inoperative", "A.XXI.3": "mode inoperative",
    "A.XXIV.1": "tax_violation",
    "V": "proposed must_call three_fourths",
}


def edition():
    sections = {}
    books = {name: project(name) for name in SHAPES}
    for key, (point, grade, file, signature) in index().items():
        assembly = {"V": "amendment", "A.XXV.4": "dispute"}.get(key, ORIGINS.get(file))
        names = [signature.split("(")[0], *ALSO.get(key, "").split()] if file else []
        if names:
            entries = books[assembly]["entries"]
            item = entries[names[0]]
            if not item["origin"].endswith(file + ".law") or not all(entries[n]["blocks"] for n in names):
                raise ValueError((key, names))
        sections[key] = dict(point=point, grade=grade, url=source(key), book=assembly, names=names)
    return dict(sections=sections, books=books)


if __name__ == "__main__":
    data = edition()
    print(len(data["sections"]), "provisions,", len(data["books"]), "projections checked")
