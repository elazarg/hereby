"""Build a self-contained browser for the verified cases and challenges."""
import json
from pathlib import Path
import sys
from check import HERE, assess, metadata, require, verify
from review import challenge_sets

SECTIONS = {
    "emea": "Domestic & regional", "pacific": "Domestic & regional", "oceania": "Domestic & regional",
    "traditions": "Religious texts", "texts": "Religious texts", "treaties": "Treaties",
    "games": "Games", "standards": "Standards",
}


def section(name):
    group = name.split("/")[0]
    return "Fiction" if group.startswith("fiction-") else SECTIONS[group]


def build(directory):
    verify(HERE / "language.sha256")
    data = json.loads((directory / "data.json").read_text())
    runs = json.loads((directory / "challenges.json").read_text())
    cards = challenge_sets()
    require(len(data) == 73 and cards.keys() == runs.keys(), "incomplete run")
    for record in data:
        name, spec, run = record["name"], record["spec"], record["run"]
        require(spec == metadata(HERE / (name + ".json")) and not assess(spec, run), name)
        record["section"] = section(name)
        record["text"] = (HERE / (name + ".book")).read_text()
        record["challenges"] = {}
        for card in cards.get(name, []):
            title = card["reading"].splitlines()[0].split('"')[1]
            hits = runs[name][title]
            actual = {tuple(h[1:]) for h in hits if h[1] in spec["queries"]}
            require(actual == set(map(tuple, card["expected"])), "challenge mismatch")
            record["challenges"][title] = dict(card, hits=hits)
    data.sort(key=lambda r: (r["spec"]["jurisdiction"], r["spec"]["title"]))
    text = json.dumps(data, ensure_ascii=False, separators=(",", ":")).replace("<", r"\u003c")
    page = (HERE / "explorer.html").read_text().replace("/*RECORDS*/[]", text)
    (directory / "law-trial-23.html").write_text(page)


if __name__ == "__main__":
    build(Path(sys.argv[1]))
