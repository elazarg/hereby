"""Check the Hebrew book with lawbook and make a portable, read-only reader."""
import argparse
import json
from pathlib import Path
import re
import subprocess

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]


def quoted(line):
    return re.findall(r'"([^"]*)"', line)


def section(label):
    return re.split(r'[ (]', label, maxsplit=1)[0]


def index(src, evidence, trace):
    # This reader targets the short Hebrew form with a single case key per reading.
    # Lean checks the book and supplies every hit, including hidden bindings.
    sections = {}
    for line in (HERE / "sections.txt").read_text().splitlines():
        key, title = line.split(" ", 1)
        if key == "#":
            group = title
        else:
            sections[key] = dict(title=title, group=group, rules=[])

    roles, inputs, body = src.strip().split("\n\n")
    declarations = {quoted(line)[0]: line for block in (roles, inputs)
                    for line in block.splitlines()[1:]}
    labels = {}
    for line in body.splitlines()[1:]:
        if line.startswith('  "'):
            head = quoted(line)[0]
            declarations[head] = line
        elif line.startswith('    לפי "'):
            label = quoted(line)[0]
            if label in labels:
                raise ValueError(label)
            labels[label] = head
            sections[section(label)]["rules"].append([head, line])
        else:
            raise ValueError(f"Unsupported source line {line}")

    rows = {}
    for block in evidence.strip().split("\n\n")[1:]:
        title, *lines = block.splitlines()
        name, = quoted(title)
        facts = {}
        for line in lines:
            key, case, *args = quoted(line)
            if case != "א" or not line.startswith("מתקיים ") or key in facts:
                raise ValueError(line)
            facts[key] = args
        rows[name] = dict(facts=facts, hits={})

    observed = set()
    reports = []
    for line in trace.splitlines():
        if line.startswith("גרסה "):
            name, = quoted(line)
            reports.append(name)
        else:
            head, case, label, *_ = quoted(line)
            if case != "א" or labels[label] != head:
                raise ValueError(line)
            rows[name]["hits"][label] = line.partition(" כאשר ")[2]
            observed.add(label)
    if list(rows) != reports or len(sections) != 81 or set(map(section, observed)) != set(sections):
        raise ValueError("Missing report or section without a demonstrated rule")
    # Read the same controlled vocabulary as the Hebrew converter. Only the
    # syntax between quoted identifiers is eligible for keyword matching.
    translation = (ROOT / "Law/Book/Translation.lean").read_text()
    table = translation.split("def phrases :", 1)[1].split("private def lexicon", 1)[0]
    lexicon = {he: en for en, he in re.findall(r'\("([^"]+)",\s*"([^"]+)"\)', table)}
    return dict(lexicon=lexicon, order=list(sections), sections=sections, declarations=declarations, rows=rows,
                clauses=len(labels), exercised=len(observed), source=src+"\n"+evidence)


def check(data):
    outputs = {quoted(line)[0]: head for sec in data["sections"].values()
               for head, line in sec["rules"]}
    results = {name: {outputs[label] for label in row["hits"]}
               for name, row in data["rows"].items()}
    gate = "מעבר בשערי האחריות לעבירה מושלמת רגילה"
    contrasts = [
        (gate, "ביום הולדת 12", "לפני גיל האחריות"),
        (gate, "מעשה בישראל", "ספק שלא הוסר"),
        (gate, "חיקוק זמני", "ביטול האיסור"),
        (gate, "חריג לפליליות כפולה", "חוץ ללא פליליות כפולה"),
        (gate, "חובה לעמוד בסכנה", "צורך"),
        ("מחצית העונש העיקרי בשל מסייע", "סיוע לעוון", "סיוע לחטא"),
        ("פטור מניסיון", "ניסיון וחרטה", "ניסיון בלתי אפשרי"),
        ("לילה", "חריג לפליליות כפולה", "חוץ ללא פליליות כפולה"),
        ("לילה", "לפני גיל האחריות", "ביום הולדת 12"),
        ("ניתן לבחון חריגה לאחר מעבר בשערי המודל", "שיקום", "חומרה יתרה"),
        ("גזירה במתחם לאחר מעבר בשערי המודל", "גזירה במתחם", "מעשה בישראל"),
    ]
    for result, yes, no in contrasts:
        if result not in results[yes] or result in results[no]:
            raise ValueError((result, yes, no))
    print(len(results), "readings,", len(contrasts), "contrasts,",
          data["exercised"], "/", data["clauses"], "clauses exercised")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, nargs="?", help="write a standalone HTML file")
    args = parser.parse_args()
    rules = HERE / "penal.ruleset"
    cases = HERE / "cases.evidence"
    trace = subprocess.check_output([ROOT / "lawbook", "run", rules, cases], text=True)
    data = index(rules.read_text(), cases.read_text(), trace)
    check(data)
    if args.output:
        html = (HERE / "reader.html").read_text()
        encoded = json.dumps(data, ensure_ascii=False).replace("<", r"\u003c")
        args.output.write_text(html.replace("/*BOOK*/", encoded))


if __name__ == "__main__":
    main()
