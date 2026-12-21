"""Test the small books against independent calculations and broken variants."""
from itertools import product
import json
from pathlib import Path
import shutil
import subprocess
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
LAW = HERE.parents[1] / ".lake/build/bin/law"


def run(*args, status=0):
    # A client should be usable outside the framework checkout.
    proc = subprocess.run([LAW, *args], cwd=HERE, capture_output=True, text=True)
    if proc.returncode != status:
        raise AssertionError((args, proc.returncode, proc.stdout, proc.stderr))
    return proc.stdout.strip()


def check(actual, expected, *where):
    if actual != expected:
        raise AssertionError((where, actual, expected))


def value(tree, record):
    while not isinstance(tree, bool):
        if "provider" in tree:
            key = tree["provider"]
            field = (key["key"], key["subject"])
        else:
            field = tree.get("finding", tree.get("report"))
        tree = tree["yes" if record[field] else "no"]
    return tree


def question(book, target, *flags):
    return json.loads(run("ask", book, target, *flags, "--full-json"))


def scope():
    book = "scope.law"
    named = [question(book, f"completed(port,{p})") for p in ("Ada", "Bo")]
    shared = json.loads(run("why", book, "eligible(port)", "--json"))
    team = question(book, "team_eligible(port)")
    separated = []
    for va, vb, sa, sb in product([False, True], repeat=4):
        record = dict(va=va, vb=vb, sa=sa, sb=sb)
        persons = dict(Ada=va and sa, Bo=vb and sb)
        for report in [*named, shared, team]:
            check(value(report["domain"], record), True, record)
        check([value(q["condition"], record) for q in named], list(persons.values()), record)
        check({dict(g["witnesses"])["p"]: value(g["condition"], record)
               for g in shared["grounds"]}, persons, record)
        check(value(shared["condition"], record), any(persons.values()), record)
        check(value(team["condition"], record), (va or vb) and (sa or sb), record)
        if value(shared["condition"], record) != value(team["condition"], record):
            separated.append((va, vb, sa, sb))
    check(separated, [(False, True, True, False), (True, False, False, True)])


def grounds():
    book = "grounds.law"
    targets = ["assessed", "either", "separately", "certifies_severity", "certifies_some_basis"]
    reports = {name: json.loads(run("why", book, name + "(A)", "--json")) for name in targets}
    for assessment, severity, context in product([False, True], repeat=3):
        record = dict(assessment=assessment, severity=severity, context=context)
        outcome = severity or context
        for name, wanted in zip(targets, [assessment, outcome, outcome, False, outcome], strict=True):
            report = reports[name]
            check(value(report["domain"], record), True, name, record)
            check(value(report["condition"], record), wanted, name, record)
        def active(name):
            return {g["label"] for g in reports[name]["grounds"] if value(g["condition"], record)}
        check(active("either"), {"Alternative"} if outcome else set(), record)
        check(active("separately"), {k for k, v in [("Seriousness", severity), ("Circumstances", context)] if v}, record)


def recall():
    book = "recall.law"
    for target, answer in [("always_one()", True), ("fixed_choice()", False), ("can_act()", True)]:
        result = question(book, target)
        check((result["domain"], result["condition"]), (True, answer), target)
    reports = ("reads_monday", "alarm")
    sufficient = json.loads(run("reports", book, "recall", *reports, "--json"))
    policy = json.loads(run("inquire", book, "recall", *reports, "--json"))
    check(policy["maxRequests"], 2)
    for subset in product([False, True], repeat=2):
        check(value(sufficient, dict(zip(reports, subset))), all(subset))
    for day, fault in product([False, True], repeat=2):
        # Replay the actual tree. Either order of questions is acceptable.
        observed = {"reads_monday": day != fault, "alarm": fault}
        node = policy["tree"]
        while "ask" in node:
            report = node["ask"]
            signal = [report + "()"] if observed[report] else []
            node, = [b["then"] for b in node["branches"] if b["signal"] == signal]
        check(node["actions"], ["recall(red)" if day else "recall(blue)"], observed)


def dispatch():
    book = "dispatch.parts"
    run("verify", book)
    for field in ("actor", "tick", "parcel"):
        pair = json.loads(run("forget", book, "released", "signed." + field, "--json"))["difference"]
        check(pair["first"]["holds"], not pair["second"]["holds"], field)
    tea = json.loads(run("why", book, "released(tea)", "--json"))
    rice = question(book, "released(rice)")
    final = question(book, "holds(Cy,2)")
    for bits in product([False, True], repeat=5):
        record = dict(zip(("stop", "early", "first", "second", "other"), bits))
        stop, _, first, second, other = bits
        approved = first if stop else second
        for answer in (tea, rice, final):
            check(value(answer["domain"], record), True, record)
        check(value(final["condition"], record), not stop, record)
        check(value(rice["condition"], record), other and not stop, record)
        check(value(tea["condition"], record), approved, record)
        witnesses = [dict(g["witnesses"]) for g in tea["grounds"] if value(g["condition"], record)]
        check(witnesses, [{"p": "Ada" if stop else "Bo", "t": "1"}] if approved else [], record)


def repairs():
    q, e = ("attendance_known()", "quorum()"), ("fraction_known()", "enough()")
    tests = ["quorum()", "enough()", "authorized()", "both_failed()"]
    books = {b: [question(b, t) for t in tests] for b in ("repairs.law", "roll.parts")}
    run("verify", "fund.parts")
    draws = {n: question("fund.parts", f"may_pay({n})") for n in (4, 5, 7)}
    for bits in product([False, True], repeat=4):
        record = dict(zip(("five", "six", "seven", "strict"), bits))
        counts = [n for n, on in zip((5, 6, 7), bits) if on]
        for draw in draws.values():
            check(value(draw["domain"], record), len(counts) <= 1, bits)
        for book, answers in books.items():
            admitted = len(counts) == 1 or (not counts and book == "repairs.law")
            for result in answers:
                check(value(result["domain"], record), admitted, book, bits)
            if not admitted:
                continue
            for provider_q, provider_e in product([False, True], repeat=2):
                record.update({q: provider_q, e: provider_e})
                quorum = counts[0] >= 6 if counts else provider_q
                fraction = not bits[-1] or (counts[0] <= 6 if counts else provider_e)
                check([value(a["condition"], record) for a in answers],
                      [quorum, fraction, quorum and fraction, not (quorum or fraction)], book, record)
                if book == "repairs.law":
                    for covered, same in product([False, True], repeat=2):
                        combined = dict(record, covered=covered, same=same)
                        amount = 4 if not covered else 5 if same else 7
                        permitted = amount <= 5 or (quorum and fraction)
                        check([n for n, a in draws.items() if value(a["condition"], combined)],
                              [amount] if permitted else [], combined)
    check(books["roll.parts"][-1]["condition"], False)
    check(question("fund.parts", "may_pay(7)", "--without", "Emergency repair")["condition"], False)
    for target in ("may_pay(5)", "due(7)"):
        ordinary = question("fund.parts", target)
        changed = question("fund.parts", target, "--without", "Emergency repair")
        for key in ("domain", "condition"):
            check(changed[key], ordinary[key], target, key)


def flood():
    run("verify", "flood.parts")
    answers = {n: question("flood.parts", f"due({n})") for n in (4, 5, 7)}
    for same, covered in product([False, True], repeat=2):
        record = {"same": same, "covered": covered}
        for answer in answers.values():
            check(value(answer["domain"], record), True, record)
        check([n for n, result in answers.items() if value(result["condition"], record)],
              [4 if not covered else 5 if same else 7], record)
    pair = json.loads(run("forget", "flood.parts", "due", "arose.incident", "--json"))["difference"]
    check(pair["first"]["holds"], not pair["second"]["holds"])


def challenge_contracts(tmp):
    # Preserve inherited contracts by changing only one file at a time.
    for name, old, new, book, failure in [
        ("signatures", "yes initial(Ada)", "yes initial(Ada)\nyes handover(Ada,Cy,0)",
         "dispatch", "unique_custody(1)"),
        ("dispatch", "holds(p,t)", "holds(p,@0)", "dispatch", "signed_release(tea)"),
        ("flood", "if insured(x)", "if x = @stock and insured(x)", "flood", "paid_in_full("),
        ("flood", "total = sum i:Incident,a:Award (payment(i,a))", "total = 4:Total", "flood", "total_matches()"),
        ("damage", "Total = 4, 5, 7", "Total = 4, 5", "flood", "result_available()"),
    ]:
        path = tmp / (name + ".law")
        original = path.read_text()
        check(original.count(old), 1, old)
        path.write_text(original.replace(old, new))
        manifest = tmp / (book + ".parts")
        report = run("verify", manifest, status=2)
        check("failed at " + failure in report, True, report)
        if name == "signatures":
            run("verify", manifest, tmp / "dispatch.contract")
        if name == "damage":
            output = run("value", manifest, "sum i:Incident,a:Award (payment(i,a))", "--into", "Total", status=2)
            check(any(row.startswith("7 ") and "outside Total" in row for row in output.splitlines()), True, output)
        path.write_text(original)


def projection(tmp):
    for language in ("en", "he"):
        run("inspect", "repairs.law", language, "repairs.terms", "--styles")
        page = tmp / "rule.txt"
        page.write_text(run("publish", "roll.parts", language, "@"))
        check(run("--prose", language, "@roll.parts", "source", page), run("source", "roll.parts"), language)


if __name__ == "__main__":
    scope()
    grounds()
    recall()
    dispatch()
    repairs()
    flood()
    with TemporaryDirectory() as folder:
        copy = Path(folder) / "client"
        shutil.copytree(HERE, copy)
        challenge_contracts(copy)
        projection(copy)
    print("Small books · witness scope, grounds, report policies, transfer witnesses, attendance, incident caps and five rejected variants")
