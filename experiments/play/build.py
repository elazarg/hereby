"""Build a standalone reader and check its examples against the expected results."""

import json
from pathlib import Path
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
# Select questions and readings by name so a changed order cannot change the tour.
ARCHIVE = [
    ("games/chess", "touch alone", ["offer open", "A", "G"]),
    ("games/go", "black last and agreed", ["[must] pass again", "White", "G"]),
    ("fiction-classics/looking-glass", "same date three perspectives",
     ["promise unavailable when due", "Ada", "Tue"]),
    ("fiction-robots/three-laws", "human interests collide", ["incompatible directives", "R", "X"]),
    ("fiction-speculative/wall", "sheets still prohibited", ["[must not @] sleep in", "pig", "north", "VI"]),
    ("fiction-tales/council", "teacher with a pack speaker", ["two speakers", "Mowgli"]),
    ("fiction-classics/wonderland", "a yard over", ["[must] leave", "Witness", "Court"]),
]
STOPS = [(ROOT / "trials/23" / (s + ".book"), r, q) for s, r, q in ARCHIVE] + [
    (ROOT / "experiments/promises/jam.book", "Promise on Monday, refusal on Tuesday",
     ["promised but unavailable", "Queen", "Ada", "jam", "Tuesday"]),
    (ROOT / "experiments/turns/lantern.book", "Opening", ["next dark", "B", "F"]),
]


def verify(book, path, reading, question):
    ref = json.loads(path.with_suffix(".json").read_text())
    names = [r["name"] for r in book["rows"]]
    if book["title"] != path.stem or names != list(ref["cases"]):
        raise ValueError(f"Changed readings in {path.stem}")
    targets = [[key, *args] for key, args in book["targets"]]
    if not set(ref["queries"]) <= {q[0] for q in targets}:
        raise ValueError(f"Missing question in {path.stem}")
    for row in book["rows"]:
        actual = [q for q, a in zip(targets, row["answers"], strict=True)
                  if q[0] in ref["queries"] and a[0] == "supported"]
        if sorted(actual) != sorted(ref["cases"][row["name"]]):
            raise ValueError(f"Changed results for {path.stem} / {row['name']}")
    if question not in ref["cases"][reading]:
        raise ValueError(f"Unsupported opening example for {path.stem}")
    return {**{k: ref[k] for k in ("jurisdiction", "title", "question", "scope", "limits", "citation", "url")},
            "row": names.index(reading), "target": targets.index(question)}


def build(output):
    paths = [path for path, _, _ in STOPS]
    subprocess.run(["lake", "build", "Law.AuditReport", "Law.Explanation"], cwd=ROOT, check=True)
    with tempfile.TemporaryDirectory() as tmp:
        draft = Path(tmp) / "reader.html"
        subprocess.run(["lake", "env", "lean", "--run", "experiments/instances/Reader.lean",
                        draft, *paths], cwd=ROOT, check=True)
        header, data = draft.read_text().split("const books=", 1)
    books, end = json.JSONDecoder().raw_decode(data)
    for n, (book, (path, reading, question)) in enumerate(zip(books, STOPS, strict=True), 1):
        guide = book["guide"] = verify(book, path, reading, question)
        print(f"{path.stem}  #{n}/{guide['row']+1}/{guide['target']+1}/0")
    payload = json.dumps(books, ensure_ascii=False, separators=(",", ":")).replace("<", r"\u003c")
    output.write_text(header + "const books=" + payload + data[end:])


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit("usage: python3 experiments/play/build.py OUTPUT.html")
    build(Path(sys.argv[1]))
