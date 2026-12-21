"""Check the focused cases and, optionally, the pinned Israeli statutes."""
from argparse import ArgumentParser
from functools import cache
from itertools import product
import json
import os
from pathlib import Path
from shutil import copytree
from subprocess import PIPE, run
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
LAW = Path(os.environ.get("LAW", ROOT / ".lake/build/bin/law")).resolve()
REVISION = "a2d6973da15815d0463f90da77a3e706636e7131"


def call(command, book, *args, status=0):
    result = run([LAW, command, book, *args], capture_output=True, text=True)
    if result.returncode != status:
        raise AssertionError((command, book, args, result.stdout, result.stderr))
    return (result.stdout + result.stderr).strip()


@cache
def source(book):
    return call("source", book)


def change(folder, book, *edits):
    lines = source(book).splitlines()
    for before, after in edits:
        if lines.count(before) != 1:
            raise AssertionError((book, before))
        lines[lines.index(before)] = after
    path = folder / "changed.law"
    path.write_text("\n".join(lines) + "\n")
    return path


def expect(book, query, expected, *flags):
    answer = call("ask", book, query, *flags)
    if answer != expected:
        raise AssertionError((query, expected, answer))


def report(book, query):
    result = json.loads(call("why", book, query, "--json"))
    if result["domain"] is not True:
        raise AssertionError(("unexpected restriction", query, result["domain"]))
    return result


def truth(condition, facts):
    while not isinstance(condition, bool):
        key = condition.get("finding") or condition["pending"]
        condition = condition["yes" if facts[key] else "no"]
    return condition


def profiles(folder, book):
    # Vary the two interpretations independently. The facts about the loan
    # and the identity of the breach are shared by both remedy questions.
    edits = [
        ("yes same_breach(loan, book)", "vary same_breach(loan, book) = linked"),
        ("no שכירות.שוכר_ידע_בכריתה(book)", "vary שכירות.שוכר_ידע_בכריתה(book) = borrower"),
    ]
    for issue, text in [("enforcement", "s28b"), ("damages", "s28a")]:
        edits += [
            (f"yes test_available({text})",
             f"vary test_available({text}) = test_{issue}\n"
             f"vary assessment({issue}, {text}, loan) = manual_{issue}"),
            (f"yes all_texts({issue}, loan)",
             f"vary all_texts({issue}, loan) = complete_{issue}\n"
             f"vary further_exception({issue}, loan) = more_{issue}"),
        ]
    varied = change(folder, book, *edits)
    names = ["linked", "borrower", "knew"] + [
        f"{key}_{issue}" for issue in ("enforcement", "damages")
        for key in ("test", "manual", "complete", "more")]
    conditions = {issue: report(varied, query)["condition"] for issue, query in [
        ("breach", "תרופות.הפרה(loan)"), ("scope", "loan.answer(nonconformity,loan)"),
        ("enforcement", "תרופות.זכאות_לאכיפה(loan)"), ("damages", "תרופות.עילה_לפיצויים(loan)")]}
    for bits in product([False, True], repeat=len(names)):
        facts = dict(zip(names, bits))
        expected = {"breach": True, "scope": facts["linked"]}
        for issue in ("enforcement", "damages"):
            permitted = not facts["linked"]
            if issue == "damages" and facts["knew"] and not facts["borrower"]:
                permitted = True
            if not facts["test_" + issue]:
                permitted = not facts["manual_" + issue]
            if not facts["complete_" + issue] and facts["more_" + issue]:
                permitted = False
            expected[issue] = permitted
        observed = {k: truth(v, facts) for k, v in conditions.items()}
        if expected != observed:
            raise AssertionError((facts, observed, expected))


def gaps(folder, book, loan, rental, item):
    enforce = f"תרופות.זכאות_לאכיפה({loan})"
    enforce_rent = f"תרופות.זכאות_לאכיפה({rental})"
    damages = f"תרופות.עילה_לפיצויים({loan})"
    link = f"same_breach({loan}, {item})"
    missing = change(folder, book, ("yes " + link, ""))
    expect(missing, enforce, "¬awaiting " + link)
    condition = report(missing, damages)["condition"]
    for known, same in product([False, True], repeat=2):
        if truth(condition, {"knew": known, link: same}) != (known or not same):
            raise AssertionError((damages, condition, known, same))
    expect(missing, f"תרופות.הפרה({loan})", "always")
    expect(missing, enforce_rent, "always")
    basis = change(folder, book, (f"yes all_texts(basis, {loan})", ""))
    expect(basis, f"תרופות.הפרה({loan})", f"¬awaiting further_exception(basis, {loan})")
    expect(basis, enforce, "never")
    expect(basis, enforce_rent, "always")
    no_code = change(folder, book, ("yes test_available(s28b)", ""))
    for claim, query in [(loan, enforce), (rental, enforce_rent)]:
        expect(no_code, query, f"¬awaiting assessment(enforcement, s28b, {claim})")
    expect(no_code, damages, "?knew")
    partial = change(folder, book, (f"yes all_texts(enforcement, {loan})", ""),
                     (f"yes all_texts(enforcement, {rental})", ""))
    expect(partial, enforce, "never")
    expect(partial, enforce_rent, f"¬awaiting further_exception(enforcement, {rental})")
    expect(partial, damages, "?knew")
    missing_cases = change(folder, book, (f"yes all_agreements({loan})", ""),
                           (f"yes all_agreements({rental})", ""))
    expect(missing_cases, enforce, "never")
    expect(missing_cases, enforce_rent, f"¬awaiting another_loan({rental})")
    call("verify", missing_cases, HERE / "loan.contract")


def focused(folder):
    book = HERE / "loan.parts"
    call("verify", book)
    call("verify", book, HERE / "loan.contract")
    for language in ["en", "he"]:
        call("inspect", book, language, "@")
    profiles(folder, book)
    gaps(folder, book, "loan", "rental", "book")
    rejected = change(folder, book, ("yes same_breach(loan, book)", "no same_breach(loan, book)"))
    expect(rejected, "תרופות.זכאות_לאכיפה(loan)", "always")
    expect(rejected, "תרופות.עילה_לפיצויים(loan)", "always")
    witness = report(book, "loan.listed(loan_breach,loan)")["grounds"]
    if [g["witnesses"] for g in witness if g["condition"] is True] != [[["there", "book"]]]:
        raise AssertionError(witness)
    print("Legal questions · 2,048 profiles, both languages, evidence gaps and identity", flush=True)


def writing(folder):
    book = HERE / "writing/example.parts"
    probe = book.with_name("open.parts")
    call("concepts", book, probe)
    for path in (book, probe):
        call("verify", path)
    call("verify", probe, probe.with_name("file.contract"))
    # Even a warning that this file is mixed cannot recover which
    # statement supplied the content. Uniform files are checked above.
    diff = call("preserve", probe, "test.records", "--from", "by_file", "mixed", status=2)
    if "answers differ for test.records(" not in diff or "mixed(" not in diff:
        raise AssertionError(diff)
    for language in ("en", "he"):
        call("inspect", book, language, "@", "--styles")
    for question, answer in {
        "requires(gift,second,written_document)": "always",
        "requires(waiver,first,written_document)": "never",
        "form.present(gift,second,writing)": "always",
        "form.met(gift,second,writing)": "never",
        "form.met(gift,second,written_document)": "never",
        "form.met(gift,first,written_document)": "always",
        "form.met(land,first,written_document)": "always",
        "common_record(first)": "?land_content",
        "form.met(waiver,first,writing)": "?by_text",
        "form.met(waiver,second,writing)": "never",
        "instrument(transfer)": "?right_record",
        "instrument(first)": "never",
    }.items():
        expect(book, question, answer)
    # The same part must carry both the content and the writing. A
    # free-standing message can be in writing without being in the packet.
    questions = {
        "form.present(gift,first,written_document)": [["record", "packet"]],
        "form.records(gift,packet,first)": [["expression", "terms"]],
        "form.present(waiver,first,writing)": [["expression", "message"]],
        "form.records(waiver,packet,first)": [["expression", "message"]],
    }
    evidence = [report(book, q)["grounds"] for q in questions]
    for by_text, separate in product([False, True], repeat=2):
        facts = dict(by_text=by_text, separate=separate)
        for rows, witness, active in zip(evidence, questions.values(),
                                         [True, True, by_text, by_text and not separate], strict=True):
            hits = [row["witnesses"] for row in rows if truth(row["condition"], facts)]
            if hits != ([witness] if active else []):
                raise AssertionError((facts, witness, hits))

    summary = book.with_name("summary.parts")
    diff = call("preserve", summary, "form.met", "--from", "requires", "covers",
                "has_writing", "instrument", status=2)
    if "form.met(waiver, first, writing)" not in diff or "written(message)" not in diff:
        raise AssertionError(diff)
    diff = call("preserve", book, "common_record", "--from", "form.met", status=2)
    if "common_record(first)" not in diff or "land_terms(terms, first)" not in diff:
        raise AssertionError(diff)
    call("preserve", book, "common_record", "--from", "requires", "form.records")
    missing = json.loads(call("forget", book, "instrument", "handed.record", "--json"))["difference"]
    if not missing or missing["question"] != "instrument(transfer)":
        raise AssertionError(missing)
    # Unsettled membership, an unrelated record and another recipient.
    reopened = call("reopen", book, "form.met(gift,second,written_document)", "contains(packet,memo)")
    if "never → awaiting contains(packet, memo)" not in reopened:
        raise AssertionError(reopened)
    for wrong in ("entitles(voucher, Bo, piano)", "entitles(voucher, Noa, flat)"):
        expect(change(folder, book, ("yes entitles(voucher, Noa, piano)", "yes " + wrong)),
               "instrument(transfer)", "never")
    not_a_document = change(folder, book, ("yes document(packet)", ""))
    expect(not_a_document, "form.met(gift,first,written_document)", "never")
    expect(not_a_document, "form.met(waiver,first,writing)", "?by_text")
    print("Writing · two forms, separate contents and delivery of the right instrument", flush=True)


def pinned(folder, repo, manifest):
    # Read only the cited Git blobs. Neither a new checkout nor local
    # changes to the legislative history affect this comparison.
    local = folder / "law"
    local.mkdir()
    for name in ["library", "lexicons"]:
        (local / name).symlink_to(ROOT / name, target_is_directory=True)
    papers = copytree(HERE, local / "examples/issues")
    book = papers / "israel" / manifest
    tree = folder / "lawbook-israel"
    for line in book.read_text().splitlines():
        if line.startswith("book "):
            dest = (book.parent / line.split()[1]).resolve()
            name = dest.relative_to(tree)
            data = run(["git", "-C", repo, "show", f"{REVISION}:{name}"],
                       check=True, stdout=PIPE).stdout
            dest.parent.mkdir(parents=True, exist_ok=True)
            dest.write_bytes(data)
    return book


def boundaries(book):
    # Work on a second manifest inside the temporary replay. Check these
    # edits before flattening, while the assembly still knows the boundary.
    path = book.with_name("boundary.parts")
    links = book.with_name("links.law").read_text()
    call_site = "שכירות.חייב_משכיר_לתקן(@repairs,l)"
    assert links.count(call_site) == 1
    book.with_name("wrong.law").write_text(links.replace(call_site, call_site.replace("@repairs", "@principal")))
    path.write_text(book.read_text().replace("interpretation links.law", "interpretation wrong.law"))
    failure = call("source", path, status=1)
    if "Lease 7 Repair" not in failure or "expose שכירות.חייב_משכיר_לתקן at repairs" not in failure:
        raise AssertionError(failure)

    # A fact missing from the original record gains one cell, visible to
    # both applications. An outside rule can still differ between them.
    path.write_text(book.read_text() + "\nrecord additional.law\n")
    book.with_name("additional.law").write_text("vary שכירות.מקרקעין(חנות) = land\n")
    for purpose in ["principal", "repairs"]:
        expect(path, f"שכירות.תיקון_דיני_מקרקעין({purpose},חנות)", "?land")


def gift(folder, repo):
    book = pinned(folder, repo, "gift.parts")
    call("verify", book)
    expect(book, "התחייבות(first)", "always")
    expect(book, "התחייבות(second)", "never")
    expect(book, "רשאי_לחזור(first)", "¬?by_text")
    expect(book, "רשאי_לחזור(second)", "never")
    expect(book, "נגמרה_המתנה(transfer)", "?right_record")
    relied = change(folder, book, ("yes future_gift(first)",
                    "yes future_gift(first)\nyes שינה_מצבו_בהסתמך_על_ההתחייבות(first)"))
    expect(relied, "רשאי_לחזור(first)", "never")
    outside = change(folder, book, ("yes אין_הוראות_מיוחדות_בדין_אחר(transfer)",
                                  "no אין_הוראות_מיוחדות_בדין_אחר(transfer)"))
    expect(outside, "instrument(transfer)", "?right_record")
    expect(outside, "העברת_בעלות(transfer)", "העברת_בעלות(transfer) awaiting חלות_דרכי_ההקניה(transfer)")
    print(f"Gift Law · linked at {REVISION[:7]}, withdrawal, reliance, delivery and scope", flush=True)


def civil(folder, repo):
    book = pinned(folder, repo, "civil.parts")
    boundaries(book)
    call("verify", book)
    call("verify", book, HERE / "israel/civil.contract")
    call("concepts", book, HERE / "loan.parts")
    gaps(folder, book, "השאלה", "השכרה", "ספר")
    # The same agreement is assessed for two legal purposes.
    expect(book, "formed(הסכם)", "¬?new_form")
    expect(book, "negotiation_duty(הסכם)", "always")
    talks = change(folder, book, ("no external_rule(negotiations, statute, talks)",
                                  "yes external_rule(negotiations, statute, talks)"))
    expect(talks, "formed(הסכם)", "¬?new_form")
    expect(talks, "negotiation_duty(הסכם)", "never")
    # An open order question matters for a lease, not for §61(a).
    no_order = change(folder, book, ("no external_rule(repair, order, window)", ""),
                      ("yes external_rule(negotiations, order, talks)", ""))
    expect(no_order, "duty_to_repair(חנות)", "¬awaiting external_rule(repair, order, window)")
    expect(no_order, "שמירה.שמירה_טפלה(חלון)", "always")
    expect(no_order, "שמירה.אחראי(חלון)", "never")
    expect(no_order, "negotiation_duty(הסכם)", "always")
    expect(no_order, "duty_to_repair(מחסן)", "never")
    custody = change(folder, book, ("yes certified(custody, gate)", ""))
    expect(custody, "שמירה.אחראי(שער)", "¬awaiting further_rule(custody, gate)")
    expect(custody, "שכירות.שומר_שכר_טפל(principal,מחסן)", "always")
    expect(custody, "שמירה.אחראי(חלון)", "never")
    expect(book, "שמירה.אחראי(חלון)", "always", "--without", "Lease 24 Status")
    expect(book, "duty_to_repair(חנות)", "never", "--without", "Lease 24 Status")
    missing = change(folder, book, ("yes same_defect(ספר, סוג)", ""))
    expect(missing, "reliance(ספר)", "awaiting same_defect(ספר, סוג)")
    # Withdrawing a required record index differs from missing evidence.
    for alternative in ["", "yes custody_file(שער, volume)"]:
        invalid = change(folder, book, ("yes custody_file(שער, gate)", alternative))
        if "no admissible world" not in call("check", invalid, status=1):
            raise AssertionError("missing mandatory file accepted")
    # Independent grounds can both apply. Test the actual clause labels
    # and the counterpart, even when changing one leaves the answer true.
    result = report(book, "setoff(סחורה)")
    debts = report(book, "debt.listed(offset,סחורה)")
    partial = change(folder, book, ("yes all_debts(סחורה)", ""),
                     ("vary תרופות.חובות_הדדיים_לפי_החוק(חוב) = other_setoff", ""))
    expect(partial, "debt.answer(offset,סחורה)", "awaiting further_relief(offset, סחורה)")
    expect(partial, "מכר.קיזוז(סחורה)", "¬?sale_exception")
    for special, other in product([False, True], repeat=2):
        facts = {"sale_exception": special, "other_setoff": other}
        reasons = [(g["label"], g["witnesses"]) for g in result["grounds"] if truth(g["condition"], facts)]
        expected = [] if special else [("Sale 32", [])]
        if other:
            expected.append(("Remedies 20", []))
        witnesses = [g["witnesses"] for g in debts["grounds"] if truth(g["condition"], facts)]
        if witnesses != ([[["there", "חוב"]]] if other else []):
            raise AssertionError((facts, witnesses))
        if reasons != expected or truth(result["condition"], facts) != bool(expected):
            raise AssertionError((facts, reasons, expected))
    print(f"Civil law · five source books at {REVISION[:7]}, seven properties and changes to each reference")


if __name__ == "__main__":
    parser = ArgumentParser()
    parser.add_argument("--israel", type=Path, metavar="REPO", help="Git repository of lawbook-israel")
    options = parser.parse_args()
    with TemporaryDirectory() as tmp:
        focused(Path(tmp))
        writing(Path(tmp))
    if options.israel:
        with TemporaryDirectory() as tmp:
            gift(Path(tmp), options.israel)
        with TemporaryDirectory() as tmp:
            civil(Path(tmp), options.israel)
