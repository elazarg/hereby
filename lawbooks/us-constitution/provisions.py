"""Provision order, source locations and typed entry points of the Constitution."""
from pathlib import Path
import re

HERE = Path(__file__).resolve().parent
ROMAN = "I II III IV V VI VII VIII IX X XI XII XIII XIV XV XVI XVII XVIII XIX XX XXI XXII XXIII XXIV XXV XXVI XXVII".split()


def units():
    """Clauses per section, then sections per amendment. An unnumbered unit stands alone."""
    yield "Preamble"
    for article, sections in zip(ROMAN, [[1, 5, 7, 2, 4, 2, 3, 18, 8, 3], [8, 3, 1, 1],
                                         [1, 3, 2], [1, 3, 2, 1], [1], [3], [1]]):
        for section, count in enumerate(sections, 1):
            key = article if len(sections) == 1 else f"{article}.{section}"
            if count == 1:
                yield key
            else:
                for n in range(1, count + 1):
                    yield f"{key}.{n}"
    sections = {13: 2, 14: 5, 15: 2, 18: 3, 20: 6, 21: 3, 22: 2, 23: 2, 24: 2, 25: 4, 26: 2}
    for n, amendment in enumerate(ROMAN, 1):
        if n in sections:
            for section in range(1, sections[n] + 1):
                yield f"A.{amendment}.{section}"
        else:
            yield f"A.{amendment}"


def index():
    rows = {}
    for line in (HERE / "SOURCE.md").read_text().splitlines():
        if not line.startswith("|") or line.count("|") != 6 or line.startswith(("| Unit ", "| ---")):
            continue
        key, point, grade, link, question = (s.strip() for s in line.strip("|").split("|"))
        if key in rows or not point:
            raise ValueError(line)
        if grade in {"Open", "Context"}:
            if link or question:
                raise ValueError(line)
            book = None
        else:
            match = re.fullmatch(r"\[([a-z]+)\]\(\1\.law\)", link)
            if grade not in {"Rule", "Assessment", "Reading"} or not match or not question.startswith("`"):
                raise ValueError(line)
            book = match[1]
            if not any(line.split(" when ")[0] == "define " + question.strip("`")
                       for line in (HERE / (book + ".law")).read_text().splitlines()):
                raise ValueError(line)
        rows[key] = point, grade, book, question.strip("`")
    if list(rows) != list(units()):
        raise ValueError(("check provision order and omissions", set(rows) ^ set(units())))
    return rows


def source(key):
    root = "https://www.archives.gov/founding-docs/"
    parts = key.split(".")
    if parts[0] == "A":
        return root + ("bill-of-rights-transcript" if parts[1] in ROMAN[:10]
                       else "amendments-11-27#" + parts[1].lower())
    page = root + "constitution-transcript"
    if key == "Preamble":
        return page
    article = ROMAN.index(parts[0]) + 1
    suffix = "-" + parts[1] if article <= 4 and len(parts) > 1 else ""
    return f"{page}#{article}{suffix}"
