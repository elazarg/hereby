"""Which person gets credit? Test the client independently of the concept."""
import json
import os
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory


HERE = Path(__file__).resolve().parent
LAW = Path(os.environ.get("LAW", HERE.parents[2] / ".lake/build/bin/law")).resolve()


def run(*args, reject=None):
    result = subprocess.run([LAW, *args], cwd=HERE, text=True, capture_output=True, timeout=45)
    output = result.stdout + result.stderr
    if reject is not None:
        if result.returncode == 0 or reject not in output:
            raise AssertionError(f"expected {reject!r} from {args}, got {output}")
    elif result.returncode:
        raise AssertionError(output)
    return result.stdout


def contrast(book, questions, expected):
    report = json.loads(run("contrast", book, *questions, "--json"))
    answers = [tuple(row["answers"]) for row in report["examples"]]
    if set(answers) != expected or len(answers) != len(expected):
        raise AssertionError((questions, report))


def main():
    run("concepts", "return.parts", "filing.parts", "open.parts")
    for book in ("return", "filing", "open"):
        run("verify", book + ".parts")
    for book in ("filing", "open"):
        run("verify", book + ".parts", book + ".contract")

    contrast("filing.parts", ["credit.personal(Ada,licence)", "duty.met(Ada,licence)",
                              "duty.met(Bo,licence)"],
             {(True, ada, bo) for ada in (False, True) for bo in (False, True)})
    contrast("return.parts", ["owner_received(מפתח,שמעון)", "finder_returned_to(מפתח,שמעון)",
                              "credit.attributed(ראובן,מפתח)"],
             {(True, False, False), (True, False, True), (True, True, True)})
    for name in ("finder.met", "finder.unmet"):
        result = run("distinguish", "../../parts/lost.parts", "return.parts", f"{name}(ראובן,מפתח)")
        if "agree on " not in result:
            raise AssertionError(result)

    doc = json.loads(run("structure", "open.parts", "--origins"))
    fields = dict(doc["concepts"][0]["fields"])["counts_for"]
    if fields != [["party", "applicant"], ["matter", "file"], ["actor", "filer"], ["detail", "attempt"]]:
        raise AssertionError(fields)

    # A client can make a perfectly typed, substantively wrong choice.
    # Proving the template's own identities won't catch this reversal.
    with TemporaryDirectory() as tmp:
        book = Path(tmp) / "mutant.parts"
        text = (HERE / "open.parts").read_text().replace("book open.law", f"book {HERE}/open.law")
        text = text.replace("use ../../../", f"use {HERE.parents[2]}/")
        book.write_text(text.replace("party:applicant matter:file actor:filer",
                                     "actor:applicant matter:file party:filer"))
        run("verify", book)
        run("verify", book, "open.contract", reject="contract failed at direction(")
        book.write_text(text.replace("detail:attempt", "detail"))
        run("concepts", book, reject="expected FORMAL:LOCAL")
    print("Attribution · 3 clients, 7 joint answers and a detected reversal of same-type parties")


if __name__ == "__main__":
    main()
