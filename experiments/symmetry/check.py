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
    print("Exchanges passed for grants, succession, dispatch and overlapping type names.")


if __name__ == "__main__":
    run("lake", "build", "law")
    with tempfile.TemporaryDirectory() as tmp:
        check(Path(tmp))
