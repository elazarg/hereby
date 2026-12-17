"""Exercise the transformation through the ordinary book reader and evaluator."""

from pathlib import Path
import subprocess
import tempfile

LAW = ".lake/build/bin/law"
EXAMPLES = "examples/properties/"


def run(*args):
    return subprocess.run(args, check=True, text=True, stdout=subprocess.PIPE).stdout.strip()


def review(path, source, sort, *args):
    book = run("lake", "env", "lean", "--run", "experiments/symmetry/Check.lean", source, sort, *args)
    path.write_text(book + "\n", encoding="utf-8")
    run(LAW, "check", path)


def expect(path, target, expected, *flags):
    answer = run(LAW, "ask", path, target + "()", *flags)
    if answer != expected:
        raise ValueError(f"{target} expected {expected}, got {answer}")


def check(folder):
    path = folder / "expanded.law"
    review(path, EXAMPLES + "grants.parts", "Person", "proposed")
    switches = ["--vary", "Residence", "--vary", "Named award"]
    expect(path, "symmetric", "¬§Named award", *switches)
    expect(path, "missing_record", "never")
    expect(path, "breach", "(§Named award ∨ §Residence)", *switches)
    expect(path, "personal", "§Named award", *switches)
    review(path, EXAMPLES + "opening.parts", "Person", "king")
    expect(path, "missing_record", "never")
    expect(path, "lost_answer", "always")
    review(path, EXAMPLES + "brothers.parts", "Person", "king", "--fix", "John")
    expect(path, "symmetric", "always")
    review(path, EXAMPLES + "brothers.parts", "Person", "king")
    expect(path, "missing_record", "always")
    expect(path, "lost_answer", "never")
    expect(path, "symmetric", "never")
    review(path, "books/dispatch.law", "Depot", "deliver", "needed")
    expect(path, "symmetric", "always")

    # Leave names in a different type alone, including in the output.
    src = folder / "homonyms.law"
    src.write_text("""type Person = A, B
type Site = A, B
input filed(Person, Site) closed
yes filed(A,A)
yes filed(B,A)
define accepted(p:Person, s:Site)
  under Rule if filed(p,s)
""", encoding="utf-8")
    review(path, src, "Person", "accepted")
    expect(path, "symmetric", "always")
    review(path, src, "Site", "accepted")
    expect(path, "missing_record", "always")

    # A preference for a named person survives a change of role.
    src = folder / "preference.law"
    src.write_text("""type Person = Ada, Bo
role Applicant = Person
define wins(a:Applicant)
  under "Special treatment" if a = @Ada
""", encoding="utf-8")
    for target in ["Person", "Applicant"]:
        review(path, src, target, "wins")
        expect(path, "missing_record", "never")
        expect(path, "lost_answer", "always")
        expect(path, "symmetric", "never")

    # A restricted roster of records can already block the exchange.
    src = folder / "filing.law"
    src.write_text("""type Person = Ada, Bo
role Applicant = Person
input filed(Applicant) closed
yes filed(Ada)
define decided()
  under "A filing" if some a:Applicant (filed(a))
""", encoding="utf-8")
    review(path, src, "Person", "decided")
    expect(path, "missing_record", "always")
    expect(path, "lost_answer", "never")
    expect(path, "symmetric", "never")

    # Move sender, recipient and ordinary person together on both sides.
    # The register is a distinct carrier despite having the same names.
    src = folder / "delivery.law"
    src.write_text("""type Person = Ada, Bo
type Site = Ada, Bo
role Sender = Person
role Recipient = Person
role Register = Site
input sent(Sender,Recipient,Register) closed
input notified(Person) closed
vary sent(Ada,Bo,Ada) = toBo
vary sent(Bo,Ada,Ada) = toAda
vary notified(Ada) = toAda
vary notified(Bo) = toBo
define served(p:Person,s:Sender,r:Recipient,k:Register)
  under "Service" if sent(s,r,k) and notified(p) and p = r
""", encoding="utf-8")
    review(path, src, "Person", "served")
    expect(path, "missing_record", "never")
    expect(path, "lost_answer", "never")
    expect(path, "symmetric", "always")
    review(path, src, "Site", "served")
    expect(path, "symmetric", "never")
    print("Exchanges passed for grants, succession, dispatch, roles and overlapping carrier names.")


if __name__ == "__main__":
    run("lake", "build", "law")
    with tempfile.TemporaryDirectory() as tmp:
        check(Path(tmp))
