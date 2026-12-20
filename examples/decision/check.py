"""Replay the amendment exercise from the repository root after lake build."""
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


def expect(actual, expected, *where):
    if actual != expected:
        raise AssertionError((*where, actual, expected))


def publications(book):
    source = law("source", book)
    # Two imports call the same voter and motion roles by the same names.
    # Give authorization and the notice distinct phrases in both languages.
    vocab = "@"
    if book in ("notice", "referral"):
        files = ["trustees", "register", "notice"]
        if book == "referral":
            files.append("referral")
        vocab = ",".join(str(HERE / (n + ".terms")) for n in files)
    terms = "@" + str(HERE / (book + ".parts")) if vocab == "@" else vocab
    with TemporaryDirectory() as folder:
        page = Path(folder) / "page"
        for language in ["en", "he"]:
            page.write_text(law("publish", book, language, vocab))
            recovered = subprocess.check_output([LAW, "--prose", language, terms, "source", page], text=True)
            expect(recovered, source, book, language)
            yield page.read_text()


def council(book):
    for objection in [False, True]:
        yield {"objection": objection}, {
            "vote.passed(park)": book == "participants" and not objection,
            "vote.passed(school)": book == "council-half",
            "vote.passed(empty)": False,
            "vote.passed(bridge)": True,
        }


def trustees(book):
    for choices in product(["East", "West", None], repeat=3):
        facts = {name + plan: choice == plan for name, choice in zip(["ada", "bo", "cy"], choices)
                 for plan in ["East", "West"]}
        if book == "panels":
            east, west = choices[0] == "East", choices[1:] == ("West", "West")
        elif book == "trustees":
            east, west = choices.count("East") >= 2, choices.count("West") >= 2
        else:
            # Only Ada and Bo sit. Cy's signature cannot affect the registry.
            required = 1 if book == "pair-half" else 2
            east, west = (choices[:2].count(plan) >= required for plan in ["East", "West"])
        answers = {"vote.passed(East)": east, "vote.passed(West)": west,
                   "double_authorization()": east and west}
        if book in ["pair", "pair-half", "notice", "referral"]:
            answers.update({"approval()": east or west,
                            "disposition(fileEast)": east and not west,
                            "disposition(fileWest)": west and not east,
                            "disposition(close)": not (east or west)})
        if book in ("notice", "referral"):
            for plan in ("East", "West"):
                answers[f"notice.passed({plan})"] = plan in choices[:2]
        if book == "referral":
            for action in ("fileEast", "fileWest", "close"):
                answers[f"response({action})"] = answers[f"disposition({action})"]
            answers["response(refer)"] = any(choices[:2])
        yield facts, answers


def evaluate(tree, facts):
    while not isinstance(tree, bool):
        tree = tree["yes" if facts[tree["finding"]] else "no"]
    return tree


worlds = {book: list(council(book)) for book in ["council", "participants", "council-wording", "council-half"]}
trusts = ["trustees", "panels", "pair", "pair-half", "notice", "referral"]
worlds.update({book: list(trustees(book)) for book in trusts})
pages = {}
for book, records in worlds.items():
    report = law("verify", book)
    tests = ["vote.sound", "vote.complete"]
    if book in ("notice", "referral"):
        tests += ["notice.sound", "notice.complete"]
    for test in tests:
        expect(f"verified {test} " in report, True, book, report)
    pages[book] = list(publications(book))
    for target in records[0][1]:
        tree = json.loads(law("ask", book, target, "--json"))
        for facts, answers in records:
            expect(evaluate(tree, facts), answers[target], book, target, facts)

expect(law("source", "council"), law("source", "council-wording"), "wording")
for old, new in zip(pages["council"], pages["council-wording"]):
    expect(old != new, True, "the publication should change")

for book in trusts:
    status = 2 if book in ["panels", "pair-half"] else 0
    law("verify", book, HERE / "exclusive.contract", status=status)
expect(law("reports", "pair", "disposition", "approval", "vote.passed").strip(), "vote.passed")
expect(law("reports", "pair-half", "disposition", "approval", "vote.passed").strip(), "never")
expect("allows []" in law("plan", "pair-half", "disposition", "vote.passed"), True)

# Every record still has exactly one action. More distinct lists can
# nevertheless hide which action it is. Test the two information losses.
for report, count, status in [("vote.passed", 3, 0), ("notice.passed", 4, 2)]:
    summaries = law("preserve", "notice", "disposition", "--from", report, status=status)
    expect(summaries.splitlines()[0], f"admitted settings 27 · distinct summaries {count}")
law("preserve", "notice", "notice.passed", "--from", "vote.passed", status=2)
expect(json.loads(law("reports", "notice", "disposition", "vote.passed", "notice.passed", "--json")),
       {"report": "vote.passed", "yes": True, "no": False})
blocked = law("plan", "notice", "disposition", "notice.passed")
expect((blocked.startswith("no policy"), "allows []" in blocked), (True, False))

# The list still hides a distinction. Referral makes one common response
# possible without changing which entries belong in the register.
law("preserve", "referral", "response", "--from", "notice.passed", status=2)
expect(json.loads(law("inquire", "referral", "disposition", "notice.passed", "--json")), None)
policy = json.loads(law("inquire", "referral", "response", "notice.passed", "--json"))
expect(policy["maxRequests"], 1)
expect(policy["tree"]["ask"], "notice.passed")
branches = {tuple(b["signal"]): b["then"]["actions"] for b in policy["tree"]["branches"]}
east, west = "notice.passed(East)", "notice.passed(West)"
expect(set(branches), {(), (east,), (west,), (east, west)})
for signal, actions in branches.items():
    expect(("response(refer)" if signal else "response(close)") in actions, True)
expect("disagree when ¬?objection" in law("distinguish", "council", HERE / "participants.parts",
                                        "vote.passed(park)"), True)


def review(before, after, relation="vote.passed"):
    data = json.loads(law("review", before, HERE / (after + ".parts"), relation, "--json"))
    expect((data["gained"], data["lost"]), (False, False), before, after)
    expect((data["removed"], data["added"]), ([], []), before, after)
    records = worlds[before]
    names = list(records[0][0])
    alignment = data["alignment"]
    expect(alignment["beforeOnly"], [], before, after)
    expect(alignment["afterOnly"], [{"finding": "objection"}] if after == "participants" else [], after)
    expect(sorted(x["finding"] for x in alignment["shared"]), sorted(names) if before in trusts else [], after)
    for bits in product([False, True], repeat=len(names)):
        facts = dict(zip(names, bits))
        admitted = any(old == facts for old, _ in records)
        expect(evaluate(data["domain"], facts), admitted, before, after, facts)
        if not admitted:
            for result in data["results"]:
                for item in [result, *result["grounds"]]:
                    expect(evaluate(item["disagreement"], facts), False, after, facts)
    targets = {t for t in records[0][1] if t.startswith(relation + "(")}
    expect({r["target"] for r in data["results"]}, targets, before, after)
    for result in data["results"]:
        target = result["target"]
        # Each of these targets has just one possible direct ground per book.
        old_label = "File exactly the approved plans" if relation == "disposition" else "vote.Strict majority"
        new_label = "vote.At least half" if relation == "vote.passed" and after.endswith("-half") else old_label
        changed = set()
        differs = False
        for (facts, old), (other, new) in zip(records, worlds[after]):
            expect(facts, other, before, after)
            a, b = old[target], new[target]
            expect([evaluate(result[k], facts) for k in ["before", "after", "disagreement"]],
                   [a, b, a != b], after, target, facts)
            differs |= a != b
            labels = ({old_label} if a else set()) ^ ({new_label} if b else set())
            changed.update(labels)
            expect({g["label"] for g in result["grounds"] if evaluate(g["disagreement"], facts)},
                   labels, after, target, facts)
        expect({g["label"] for g in result["grounds"]}, changed, after, target)
        expect(result["witness"] is not None, differs, after, target)
        if witness := result["witness"]:
            facts = dict.fromkeys(names, False)
            facts.update({x["finding"]: x["value"] for x in witness["settings"]})
            expect(evaluate(result["disagreement"], facts), True, after, target, witness)
            for side in ["before", "after"]:
                expect(witness[side], evaluate(result[side], facts), after, target, witness)


review("council", "council-wording")
review("council", "participants")
review("council", "council-half")
review("pair", "pair-half")
review("pair", "pair-half", "disposition")
review("pair", "notice", "disposition")
review("notice", "referral", "disposition")
print("decision · ten books, two languages, both council records, all signature profiles and seven reviews")
