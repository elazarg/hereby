"""Exercise solver selection and the public command contracts on a wide record."""
import argparse
import json
from pathlib import Path
import re
from subprocess import run
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[1]
LAW = ROOT / ".lake/build/bin/law"
REGISTER = "experiments/scale/register.parts"
BULLETIN = "experiments/observations/bulletin.parts"
BOARD = "experiments/scale/board.parts"


def invoke(*args, code=0, contains=""):
    result = run([LAW, *args], cwd=ROOT, text=True, capture_output=True, timeout=60)
    if result.returncode != code or contains not in result.stdout + result.stderr:
        raise AssertionError((args, result.returncode, result.stdout[:500], result.stderr[:500]))
    return result.stdout


def bulletin(report):
    """Replay the pair as sets of publication rows without using a Law evaluator."""
    assert "records" not in report and "summaries" not in report
    pair = report["difference"]
    match = re.fullmatch(r"required\((\w+), (\d+)\)", pair["question"])
    topic, year = match.groups()
    visible = []
    for record in (pair["first"], pair["second"]):
        selected, published = set(), set()
        assert len(set(record["settings"])) == 84
        for setting in record["settings"]:
            field, item, y, value = re.fullmatch(
                r"awaiting (selected|published)\((\w+), (\d+)\)=(true|false)", setting
            ).groups()
            if value == "true":
                (published if field == "published" else selected).add((item, y))
        years = {y for _, y in published}
        assert len(selected) == len({y for _, y in selected})
        assert set(record["rows"]) == {f"published({item}, {y})" for item, y in published}
        assert set(pair["summary"]) == {f"published({y})" for y in years}
        assert record["holds"] == ((topic, year) in selected & published)
        visible.append((selected, years))
    assert visible[0] == visible[1] and pair["first"]["holds"] != pair["second"]["holds"]


def check_reports(tmp, sat):
    """A partial answer, an exact decoder, and the assumption that makes it work."""
    register = (ROOT / REGISTER).with_suffix(".law").read_text()
    reports = (ROOT / BULLETIN).with_suffix(".law").read_text()
    multiple = tmp / "multiple.law"
    limit = "assume every y:Year (count t:Topic (selected(t,y)) <= 1)"
    assert register.count(limit) == 1
    multiple.write_text(register.replace(limit, "") + "\n" + reports)
    contract = (ROOT / BULLETIN).with_suffix(".contract")
    invoke("--backend", "diagram", "verify", multiple, contract,
           code=2, contains="contract failed at agrees(")
    for method in ["diagram"] + (["sat"] if sat else []):
        backend = ["--backend", method]
        result = invoke(*backend, "verify", BULLETIN)
        for prop in ("negative_sound", "both_possible", "agrees"):
            assert f"{prop} · 42 tuples" in result
        invoke(*backend, "preserve", BULLETIN, "required", "--from", "selection", "bulletin",
               code=2, contains="answers differ for required(")
        invoke(*backend, "preserve", BULLETIN, "hit", "--from", "notices",
               code=2, contains="answers differ for hit(")
    if sat:
        # Diagram construction for this two-record task can exceed its node budget.
        invoke("--backend", "sat", "preserve", BULLETIN, "required", "--from", "selection", "hit",
               contains="1 refutation checked")
        invoke("--backend", "sat", "preserve", multiple, "required", "--from", "selection", "hit",
               code=2, contains="answers differ for required(")


def check(tmp, sat):
    check_reports(tmp, sat)
    dispatch = "examples/challenges/dispatch.parts"
    ordinary = invoke("verify", dispatch)
    assert ordinary == invoke("--backend", "reference", "verify", dispatch)
    assert "unique_custody" in ordinary and "signed_release" in ordinary
    invoke("verify", REGISTER, code=1, contains="42 Boolean parameters")
    invoke("--backend", "diagram", "--solver", "cadical", "verify", REGISTER, code=1)
    invoke("--backend", "diagram", "ask", BOARD, "possible()", code=1)
    invoke("--backend", "unknown", "verify", REGISTER, code=1, contains="unknown backend")
    spec = tmp / "board.contract"
    spec.write_text('define test()\n  under "Both" if possible() and implication()\n')
    bad = tmp / "reversed.contract"
    bad.write_text('define reversed()\n  under "Wrong" if not some y:Year (bulletin(y))\n')
    narrowed = tmp / "narrow.contract"
    narrowed.write_text("assume 1 = 1\n")
    for method in ["diagram"] + (["sat"] if sat else []):
        backend = ["--backend", method]
        inherit = invoke(*backend, "verify", dispatch)
        assert all(key in inherit for key in ("unique_custody", "signed_release"))
        invoke(*backend, "verify", REGISTER, contains="recorded · 6 tuples")
        invoke(*backend, "verify", REGISTER, bad, code=2, contains="contract failed at reversed()")
        invoke(*backend, "verify", REGISTER, narrowed, code=1, contains="cannot supply evidence")
        invoke(*backend, "forget", REGISTER, "required", "published.invalid", code=1)
        lost = invoke(*backend, "forget", REGISTER, "required", "published.topic", "--json")
        bulletin(json.loads(lost))
        safe = invoke(*backend, "forget", REGISTER, "bulletin", "published.1", "--json")
        assert json.loads(safe)["difference"] is None
        invoke(*backend, "preserve", "books/dispatch.law", "deliver", "--from", "northern", "eastern")
        invoke(*backend, "preserve", "books/dispatch.law", "needed", "--from", "-", "--grounds",
               code=2, contains="answers differ for")
        if method == "sat":
            invoke(*backend, "verify", BOARD, spec, code=1, contains="across needs 20 parameters")
            backend += ["--scopes", "diagram"]
        invoke(*backend, "verify", BOARD, spec, contains="test · 1 tuple")
        invoke(*backend, "preserve", BOARD, "separate", "--from", "possible",
               code=2, contains="answers differ for")
    if sat:
        # A selected executable must actually run. A bare negative exit is inconclusive.
        adapter = tmp / "solver wrapper"
        adapter.write_text('#!/bin/sh\n[ "$#" = 2 ] && [ -s "$1" ] || exit 3\nexit 20\n')
        adapter.chmod(0o700)
        invoke("--backend", "sat", "--solver", adapter, "verify", REGISTER,
               code=1, contains="missing LRAT")
        adapter.write_text('#!/bin/sh\nexec "$(lean --print-prefix)/bin/cadical" -q --lrat --plain "$@"\n')
        invoke("--backend", "sat", "--solver", adapter, "verify", REGISTER,
               contains="6 refutations checked")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--sat", action="store_true")
    args = parser.parse_args()
    with TemporaryDirectory() as directory:
        check(Path(directory), args.sat)
    print("CLI backends agree on inherited contracts and replay an 84-input projection.")
