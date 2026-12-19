"""Fit checks for references to other law. No outside corpus or network."""
from functools import cache
from itertools import product
import json
import os
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
LAW = Path(os.environ.get("LAW", HERE.parents[1] / ".lake/build/bin/law")).resolve()
CLIENTS = ["gift", "knesset", "hearsay", "transition", "history"]


def call(command, book, *args, status=0):
    file = book if isinstance(book, Path) else HERE / (book + ".parts")
    result = subprocess.run([LAW, command, file, *args], text=True, capture_output=True)
    if result.returncode != status:
        raise AssertionError((command, book, args, result.stdout, result.stderr))
    return (result.stdout + result.stderr).strip()


@cache
def source(book):
    return call("source", book)


def variant(folder, book, *changes):
    # All definitions, conditions and assumptions come from the assembled client.
    lines = source(book).splitlines()
    for before, after in changes:
        if lines.count(before) != 1:
            raise AssertionError((book, before))
        lines[lines.index(before)] = after
    path = folder / "variant.law"
    path.write_text("\n".join(lines) + "\n")
    return path


def expect(book, question, expected, *flags):
    actual = call("ask", book, question, *flags)
    if actual != expected:
        raise AssertionError((book, question, actual, expected))


def table(book, question, names, predicate):
    # Distinguish open cells from named findings. A constant or a differently
    # simplified expression passes exactly when every setting agrees.
    answer = json.loads(call("why", book, question, "--json"))
    if answer["domain"] is not True:
        raise AssertionError(("unexpected scope restriction", question))
    for bits in product([False, True], repeat=len(names)):
        facts = dict(zip(names, bits))
        node = answer["condition"]
        while not isinstance(node, bool):
            key = "?" + node["finding"] if "finding" in node else node["pending"]
            node = node["yes" if facts[key] else "no"]
        if node != predicate(*bits):
            raise AssertionError((book, question, facts, node))


def history(folder):
    # The older enactment acquired a different wording exactly at the
    # cutoff. A third enactment issued on that day is not strictly prior.
    expected = {"frozen": ("original",), "prior": (), "moving": ("newtext",)}
    for reading, versions in expected.items():
        report = json.loads(call("why", "history", f"ref.indexed({reading},sale)", "--json"))
        grounds = tuple(dict(g["witnesses"])["edition"] for g in report["grounds"] if g["condition"] is True)
        if grounds != versions or report["condition"] != bool(versions):
            raise AssertionError((reading, grounds, report))
    for version, value in [("original", "never"), ("replacement", "always"), ("newtext", "never"),
                           ("self", "never"), ("companion", "never")]:
        expect("history", f"eligible(prior,{version},sale)", value)
    same_act = variant(folder, "history", ("yes reach(prior, other_instrument)", "yes reach(prior, other_provision)"))
    expect(same_act, "ref.witness(prior,companion,sale)", "always")
    expect(same_act, "ref.witness(prior,self,sale)", "never")

    # Catalogue completeness cannot settle an indexed but uninterpreted text.
    # Adding an implementation that agrees with the supplied answer preserves
    # the verdict while changing the direct ground.
    for recorded, predicted in [("no", "never"), ("yes", "always")]:
        unmodeled = variant(folder, "history", ("yes modeled(newtext)",
                             recorded + " external_answer(moving, newtext, sale)"))
        expect(unmodeled, "eligible(moving,newtext,sale)", "always")
        expect(unmodeled, "ref.found(moving,sale)", predicted)
        grounds = json.loads(call("why", unmodeled, "ref.witness(moving,newtext,sale)", "--json"))["grounds"]
        labels = [g["label"] for g in grounds if g["condition"] is True]
        if labels != (["ref.External determination"] if recorded == "yes" else []):
            raise AssertionError(grounds)
    no_code = variant(folder, "history", ("yes modeled(newtext)", ""))
    expect(no_code, "ref.found(moving,sale)", "awaiting external_answer(moving, newtext, sale)")
    delayed = variant(folder, "history", ("yes starts(newtext, 2)", "yes starts(newtext, 3)"))
    expect(delayed, "eligible(moving,newtext,sale)", "never")
    expect(delayed, "ref.found(moving,sale)", "never")

    # Six independently variable facts. Only the selected provider can
    # decide the indexed text, and only on or after its effective date.
    profiles = variant(folder, "history",
        ("yes starts(newtext, 2)", "vary starts(newtext, 2) = live\nvary starts(newtext, 3) = not live"),
        ("yes modeled(newtext)", "vary modeled(newtext) = coded\nvary external_answer(moving, newtext, sale) = manual"),
        ("yes requires_notice(newtext)", "vary requires_notice(newtext) = duty"),
        ("yes exhaustive(moving, sale)", "vary exhaustive(moving, sale) = full\nvary match_if_incomplete(moving, sale) = more"))
    names = ["?live", "?coded", "?manual", "?duty", "?full", "?more"]
    table(profiles, "ref.witness(moving,newtext,sale)", names,
          lambda live, coded, manual, duty, full, more: live and (duty if coded else manual))
    table(profiles, "ref.clear(moving,sale)", names,
          lambda live, coded, manual, duty, full, more: (full or not more) and (not live or not (duty if coded else manual)))

    for old, new in [
        ("yes ends(original, 2)", ""),  # overlapping versions
        ("yes ends(original, 2)", "yes ends(original, 0)"),
        ("yes issued(older, 0)", ""),
        ("yes accepts(prior, home, statute)", ""),
        ("yes as_of(prior, sale, 2)", ""),
        ("yes as_of(prior, sale, 2)", "yes as_of(prior, sale, 1)\nyes as_of(prior, sale, 2)"),
        ("yes authority(code, home, statute)", ""),
        ("yes text_of(newtext, newrule)", ""),
    ]:
        broken = variant(folder, "history", (old, new))
        diagnostic = call("check", broken, status=1)
        if "no admissible world" not in diagnostic:
            raise AssertionError((old, diagnostic))


def examples(folder):
    for book in CLIENTS:
        call("verify", book)
        for language in ("en", "he"):
            call("inspect", book, language, "@")
    call("concepts", CLIENTS[0], *(HERE / (b + ".parts") for b in CLIENTS[1:]))
    expect("gift", "ordinary_route(ring)", "always")
    expect("gift", "ordinary_route(flat)", "never")
    expect("gift", "ref.found(transfer,flat)", "always")
    expect("gift", "registration_route(flat)", "?entry")
    expect("gift", "נגמרה(דירה)", "הקניה(דירה) awaiting בלי_דין_מיוחד(דירה)")
    expect("gift", "ordinary_route(grant)", "¬awaiting match_if_incomplete(transfer, grant)")
    # A roster certificate for one issue has no effect on another.
    expanded = variant(folder, "gift", ("yes exhaustive(transfer, ring)", "yes exhaustive(transfer, grant)"))
    expect(expanded, "ordinary_route(ring)", "¬awaiting match_if_incomplete(transfer, ring)")
    expect(expanded, "ordinary_route(grant)", "always")

    table("knesset", "clears_vote(proposal)", ["?changes", "?extra"], lambda c, x: not c or x)
    expect("knesset", "ordinary(שנייה)", "always")
    expect("knesset", "ordinary_governs(proposal)", "¬?changes")
    expect("knesset", "clears_vote(proposal)", "always", "--without", "Section 4 trigger")
    # Resolving the federal statute could be material to the truth use only.
    table("hearsay", "bar_802(proof)", ["?immediate", "external_answer(exception, federal_text, proof)"],
          lambda immediate, exception: not immediate and not exception)
    expect("hearsay", "bar_802(alert)", "never")
    # Timing for the horn does not suffice for a statement describing
    # the brakes. Add an explanation of the horn to see that route work.
    explains = variant(folder, "hearsay", ("yes during(warning, horn)",
                       "yes during(warning, horn)\nyes explains(warning, horn)"))
    expect(explains, "bar_802(proof)", "never")
    expect("hearsay", "ref.witness(exception,local_text,proof)", "never")
    # Admission is by jurisdiction/class pairs, not the product of their projections.
    pairs = variant(folder, "history", ("type Jurisdiction = home", "type Jurisdiction = home, away"),
                    ("type Authority = statute", "type Authority = statute, regulation"),
                    ("yes authority(later, home, statute)", "yes authority(later, away, statute)"),
                    ("yes accepts(moving, home, statute)",
                     "yes accepts(moving, home, statute)\nyes accepts(moving, away, regulation)"))
    expect(pairs, "eligible(moving,newtext,sale)", "never")
    expect("hearsay", "ref.witness(exception,impression,proof)", "?immediate")
    for matter in ["before", "eve"]:
        expect("transition", f"previous_law({matter})", "always")
        expect("transition", f"former_requirement({matter})", f"awaiting external_answer(earlier, earlier_text, {matter})")
    for matter in ["boundary", "after"]:
        expect("transition", f"previous_law({matter})", "never")
        expect("transition", f"former_requirement({matter})", "never")
    # Regressions from the first design review. A legal interpretation
    # fixes which reference is meant even if a partial register omits it.
    for book, old, new in [
        ("knesset", "yes reach(threshold, other_provision)", "yes reach(threshold, other_instrument)"),
        ("hearsay", "yes accepts(exception, US, statute)", ""),
        ("gift", "yes authority(Land, IL, statute)", ""),
        ("../constitution/supremacy", "yes cites(contrary, supremacy_clause)", "yes cites(contrary, grants)"),
        ("../constitution/supremacy", "yes accepts(contrary, East, state_constitution)", ""),
        ("../constitution/supremacy", "yes as_of(contrary, spending, 2)", "yes as_of(contrary, spending, 1)"),
    ]:
        bad = variant(folder, book, (old, new))
        if "no admissible world" not in call("check", bad, status=1):
            raise AssertionError((book, old))
    history(folder)


if __name__ == "__main__":
    with TemporaryDirectory() as tmp:
        examples(Path(tmp))
    print("Legal environment · five clients, source boundaries, incomplete searches, effective dates and rejected catalogues")
