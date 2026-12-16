"""Build a self-contained reading copy from the CLI. Run from the project root."""
from pathlib import Path
import json
import subprocess
import tempfile

LAW = ".lake/build/bin/law"
BOOKS = [
    ("survivorship", "Survivorship", "Lean", "Change the order of two people in one Hebrew sentence."),
    ("quorum", "Quorum", "Lean", "Change an inclusive threshold to a strict one."),
    ("hearsay", "Hearsay", "cases/us-hearsay/rules.law", "Compare the two purposes in the last ground. The scope of the exclusion is narrower than the definition."),
    ("charges", "Land charges", "cases/uk-land-charges/rules.law", "Read the conditions for each kind of purchaser separately."),
    ("gift", "Gifts", "cases/il-gift/rules.law", "The original names and provision labels are in Hebrew. Look for the three ways to transfer a gift."),
    ("preemption", "Conflicting duties", "cases/us-preemption/rules.law", "The last ground asks whether any single action satisfies both duties."),
    ("overtime", "Overtime", "cases/me-overtime/rules.law", "The final ground for exemption depends on the reading of the list."),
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
                nodes.add((piece["node"], piece["kind"], piece["code"], piece["target"], piece["slot"]))
            elif piece["text"].strip(" (),.\n"):
                raise ValueError(f"unmapped text {piece['text']!r}")
    targets = set(origins) | {node for node, *_ in nodes}
    for node, _, _, target, _ in nodes:
        if target and target not in targets:
            raise ValueError(f"{node} has no definition for {target}")
    return nodes


def edition(folder, name, path, *flags):
    terms = "views/" + name
    source = run(LAW, *flags, "source", path)
    result = {"source": source}
    for lang in ("en", "he"):
        doc = json.loads(run(LAW, *flags, "inspect", path, lang, terms))
        origins, lines = zip(*doc["source"])
        if "\n".join(lines) + "\n" != source:
            raise ValueError("source locations disagree with the source printer")
        result["origins"] = origins
        page = write(folder, lang, doc["page"])
        back = run(LAW, "--prose", lang, terms, "source", page)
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
                 ("Wife survived husband", True, False),
                 ("Husband survived wife", False, True)]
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
    if path == "Lean":
        source = run("lake", "env", "lean", "--run", "views/Example.lean", name)
        path = write(folder, "lean.law", source)
        original = edition(folder, name, path)
        result = compare(folder, name, original)
        path = "Law/Examples/" + name.title() + ".lean"
    else:
        flags = ["--lexicon", "lexicons/he.txt"] if name == "gift" else []
        result = {"editions": [edition(folder, name, path, *flags)]}
    return dict(id=name, title=title, path=path, note=note, **result)


if __name__ == "__main__":
    run("lake", "build", "law", "Law.Examples.Survivorship", "Law.Examples.Quorum")
    with tempfile.TemporaryDirectory() as tmp:
        data = [build(Path(tmp), *book) for book in BOOKS]
    template = Path("views/audit.html").read_text(encoding="utf-8")
    template = template.replace("/*INSPECTOR*/", Path("views/inspect.js").read_text(encoding="utf-8"))
    payload = json.dumps(data, ensure_ascii=False, separators=(",", ":")).replace("<", r"\u003c")
    out = Path(".lake/audit/index.html")
    out.parent.mkdir(exist_ok=True)
    out.write_text(template.replace("/*BOOKS*/[]", payload), encoding="utf-8")
    print(out)
