"""Exhaust a small office by enumerating actual policies, including all reform menus."""
from functools import cache
from itertools import product
import json
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
LAW = HERE.parents[1] / ".lake/build/bin/law"
COPIES = HERE / "copies.parts"
FILING = HERE / "filing.parts"
REFORMS = ("Early advice", "Fee waiver", "Either desk allowed", "Staff forward")
DAYS = (0, 1)
DESKS = ("east", "west")


def run(*args, status=0):
    result = subprocess.run([LAW, *args], text=True, capture_output=True, timeout=60)
    if result.returncode != status:
        raise AssertionError((args, result.returncode, result.stdout, result.stderr))
    return result.stdout


@cache
def condition(target):
    options = [item for label in REFORMS for item in ("--vary", label)]
    answer = json.loads(run("ask", COPIES, target, *options, "--full-json"))
    assert answer["domain"] is True, answer
    return answer["condition"]


def check_answer(target, switches, location, expected):
    tree = condition(target)
    while isinstance(tree, dict):
        if "finding" in tree:
            assert tree["finding"] == "east"
            on = location == "east"
        else:
            on = switches[tree["provision"]]
        tree = tree["yes" if on else "no"]
    assert tree == expected, (target, switches, location, tree, expected)


def policies(applicant, mode, switches):
    """Try all functions from {silence, east, west} to a desk for each fixed day."""
    context = f"{applicant},lease,{mode}"
    budget = {"Ana": 2, "Bo": 1}[applicant]
    early, waived, permit, forward = [mode == "reform" and switches[r] for r in REFORMS]

    def observe(day, location):
        return location if day == 1 or mode == "rota" or early else None

    def works(day, desk, location):
        if mode == "cutoff" and day == 1:
            return False
        if mode == "rota" and desk != DESKS[day]:
            return False
        if day + int(not waived) > budget:
            return False
        return desk == location or (permit and forward)

    per_record = {where: False for where in DESKS}
    informed = {where: False for where in DESKS}
    secure = False
    for day in DAYS:
        winners = []
        for replies in product(DESKS, repeat=3):
            response = dict(zip((None, *DESKS), replies))
            if all(works(day, response[observe(day, where)], where) for where in DESKS):
                winners.append(response)
        secure |= bool(winners)
        for where in DESKS:
            same = [loc for loc in DESKS if observe(day, loc) == observe(day, where)]
            check_answer(f"access.usable({context},{day})", switches, where, bool(winners))
            for desk in DESKS:
                per_record[where] |= works(day, desk, where)
                safe = all(works(day, desk, loc) for loc in same)
                informed[where] |= safe
                check_answer(f"access.safe({context},{day},{desk})", switches, where, safe)
    for where in DESKS:
        check_answer(f"entitled({applicant},lease)", switches, where, True)
        check_answer(f"access.pointwise({context})", switches, where, all(per_record.values()))
        check_answer(f"access.late_booking({context})", switches, where, all(informed.values()))
        check_answer(f"access.secure({context})", switches, where, secure)
        check_answer(f"gap({context})", switches, where, not secure)
    return secure


def compare():
    winners = []
    for bits in product((False, True), repeat=len(REFORMS)):
        switches = dict(zip(REFORMS, bits))
        # Bo at the east counter on day zero with the file actually in the west.
        check_answer("permitted(lease,reform,east)", switches, "west", switches["Either desk allowed"])
        check_answer("issues(Bo,lease,reform,0,east)", switches, "west", switches["Staff forward"])
        for mode in ("ordinary", "cutoff", "rota", "reform"):
            for name in ("Ana", "Bo"):
                if policies(name, mode, switches) and (name, mode) == ("Bo", "reform"):
                    winners.append({k for k, on in switches.items() if on})
    minimal = [w for w in winners if not any(v < w for v in winners)]
    assert len(minimal) == 3
    print("128 applicant, procedure and reform combinations agree with exhaustive policy search.")
    for package in minimal:
        print("Bo can secure a copy with", " + ".join(sorted(package)))


def change_record():
    with TemporaryDirectory() as tmp:
        for path in HERE.glob("*"):
            if path.suffix in {".lib", ".parts", ".law", ".contract"}:
                (Path(tmp) / path.name).write_bytes(path.read_bytes())
        record = Path(tmp) / "counter.law"
        book = Path(tmp) / COPIES.name
        source = record.read_text()

        # Bo learns the answer before cutoff. Ana may not read Bo's notice.
        record.write_text(source.replace("notice(Bo,lease,1)", "notice(Bo,lease,0)"))
        assert run("ask", book, "access.secure(Bo,lease,cutoff)").strip() == "always"
        assert run("ask", book, "access.secure(Ana,lease,cutoff)").strip() == "never"

        # Enough money admits waiting, but cannot extend the deadline.
        record.write_text(source.replace("funds(Bo,1)", "funds(Bo,2)"))
        assert run("ask", book, "access.secure(Bo,lease,ordinary)").strip() == "always"
        assert run("ask", book, "access.secure(Bo,lease,cutoff)").strip() == "never"

        # Removing an entitlement cannot count as delivering the benefit.
        record.write_text(source.replace("yes subject(Bo,lease)", ""))
        for question in ("gap", "access.secure"):
            assert run("ask", book, f"{question}(Bo,lease,reform)").strip() == "never"

        record.write_text(source.replace("yes funds(Bo,1)", ""))
        assert "contract failed at terms(" in run("verify", book, status=2)

        record.write_text(source.replace("yes subject(Bo,lease)", "vary subject(Bo,lease) = eligible"))
        assert "contract failed at settled(Bo, lease)" in run("verify", book, status=2)

        # A malformed provider sends the location even on day zero. Verify
        # detects the leak, and no access decision uses that hidden bit.
        record.write_text(source)
        rules = Path(tmp) / "copies.law"
        rules.write_text(rules.read_text().replace("informed(p,f,m,s) and holds(f,@east)", "holds(f,@east)"))
        assert run("ask", book, "says_east(Bo,lease,ordinary,0)").strip() == "?east"
        assert run("ask", book, "access.disclosed(Bo,lease,ordinary,0)").strip() == "never"
        assert run("ask", book, "access.secure(Bo,lease,ordinary)").strip() == "never"
        assert "contract failed at access.reply(" in run("verify", book, status=2)


def filing():
    # Compare against the original planner with and without its report.
    plan = json.loads(run("inquire", FILING, "feasible", "visible", "--json"))
    assert plan["maxRequests"] == 1 and plan["tree"]["ask"] == "visible"
    assert {tuple(b["signal"]): b["then"]["actions"] for b in plan["tree"]["branches"]} == {
        ("visible(Cy)",): ["feasible(Di)"], ("visible(Di)",): ["feasible(Cy)"]}
    assert json.loads(run("inquire", FILING, "feasible", "--json")) is None
    assert run("ask", FILING, "access.secure()").strip() == "always"
    assert run("ask", FILING, "access.secure()", "--without", "Report available").strip() == "never"
    assert run("ask", FILING, "access.pointwise()", "--without", "Report available").strip() == "always"
    print("The appointment test and the planner agree for filing with and without a report.")


if __name__ == "__main__":
    run("concepts", COPIES, FILING)
    for book in (COPIES, FILING):
        assert "verified access.diagnosis" in run("verify", book)
    compare()
    change_record()
    filing()
