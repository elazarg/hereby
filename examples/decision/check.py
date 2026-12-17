"""Run from the repository root after lake build."""
import json
import subprocess
from itertools import product
from pathlib import Path
from tempfile import TemporaryDirectory

HERE = Path("examples/decision")
LAW = ".lake/build/bin/law"


def law(command, book, *args, status=0):
    result = subprocess.run([LAW, command, HERE / (book + ".parts"), *args],
                            capture_output=True, text=True)
    if result.returncode != status:
        raise AssertionError((command, book, args, result.stdout, result.stderr))
    return result.stdout


def round_trip(book):
    source = law("source", book)
    terms = "@" + str(HERE / (book + ".parts"))
    with TemporaryDirectory() as folder:
        page = Path(folder) / "page"
        for language in ["en", "he"]:
            page.write_text(law("publish", book, language, "@"))
            recovered = subprocess.check_output([LAW, "--prose", language, terms, "source", page], text=True)
            if recovered != source:
                raise AssertionError((book, language, "the published law changed"))


def check(book, worlds):
    trees = {}
    for facts, expected in worlds:
        for target, answer in expected.items():
            if target not in trees:
                trees[target] = json.loads(law("ask", book, target, "--json"))
            tree = trees[target]
            while not isinstance(tree, bool):
                tree = tree["yes" if facts[tree["finding"]] else "no"]
            if tree != answer:
                raise AssertionError((book, target, facts, tree, answer))


def council(participants):
    for objection in [False, True]:
        yield {"objection": objection}, {
            "vote.passed(park)": participants and not objection,
            "vote.passed(school)": False,
            "vote.passed(empty)": False,
            "vote.passed(bridge)": True,
        }


def trustees(split):
    for choices in product(["East", "West", None], repeat=3):
        facts = {name + plan: choice == plan for name, choice in zip(["ada", "bo", "cy"], choices)
                 for plan in ["East", "West"]}
        east = choices[0] == "East" if split else choices.count("East") >= 2
        west = choices[1:] == ("West", "West") if split else choices.count("West") >= 2
        yield facts, {"vote.passed(East)": east, "vote.passed(West)": west,
                      "double_authorization()": east and west}


for book, worlds in [("council", council(False)), ("participants", council(True)),
                     ("trustees", trustees(False)), ("panels", trustees(True))]:
    report = law("verify", book)
    for test in ["vote.sound", "vote.complete"]:
        if f"verified {test} " not in report:
            raise AssertionError((book, test, report))
    round_trip(book)
    check(book, worlds)

if "disagree when ¬?objection" not in law("distinguish", "council", HERE / "participants.parts", "vote.passed(park)"):
    raise AssertionError("the effect of abstentions changed")
law("verify", "trustees", HERE / "exclusive.contract")
law("verify", "panels", HERE / "exclusive.contract", status=2)
print("decision · four imports, two languages, both council records and all 27 signature profiles")
