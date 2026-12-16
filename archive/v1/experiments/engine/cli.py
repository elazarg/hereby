"""Exercise the built client from outside the checkout, with physical source lines."""
from pathlib import Path
from subprocess import run
from tempfile import TemporaryDirectory
import sys

root = Path(__file__).resolve().parents[2]
native = root / ".lake/build/bin/lawbook"
book = Path(__file__).with_name("relay.book")
src = book.read_text()


def cli(*args, bad=False):
    p = run([native, *args], cwd=folder, text=True, capture_output=True)
    assert (p.returncode != 0) == bad, (args, p.stdout[:200], p.stderr)
    return p.stderr if bad else p.stdout


with TemporaryDirectory() as folder:
    path = Path(folder) / "relay.book"
    interpreted = run([sys.argv[1], "--run", "Book.lean", "check", book],
                      check=True, capture_output=True, text=True, cwd=root)
    path.write_bytes(src.replace("\n", "\r\n").encode())
    assert cli("check", path) == interpreted.stdout
    assert cli("run", path, "at", "3", "3") == cli("run", book, "at", "3", "3")
    for text, loc, reason in [
        (src.replace("Roles", "Roles "), "1:6", "trailing spaces"),
        (src.replace('  "parcel"', '\t"parcel"', 1), "2:1", "tab"),
        (src.replace("Roles", 'Roles"'), "1:7", "closing quote"),
    ]:
        path.write_text(text)
        error = cli("check", path, bad=True)
        assert f"{path}:{loc}:" in error and reason in error, error

    rules, evidence = src.split("\n\nEvidence\n")
    extra = Path(folder) / "changes"
    path.write_text(rules + "\n")
    extra.write_text("Evidence\r\n" + evidence.replace("\n", "\r\n"))
    assert cli("check", path, extra) == interpreted.stdout
    extra.write_text("Evidence\n\t" + evidence)
    assert f"{extra}:2:1:" in cli("check", path, extra, bad=True)

    for lang in ["--en", "--he"]:
        text = cli(lang, "shorten", book)
        row = next(i for i, line in enumerate(text.splitlines(), 1) if '"Cross back"' in line)
        start = text.index('"Cross back"')
        path.write_text(text[:start] + text[start:].replace('"to"', '"nobody"', 1))
        error = cli("check", path, bad=True)
        assert f"{path}:{row}:5:" in error and 'undeclared role "nobody"' in error, error
    print("Native client · interpreter agreement, separate evidence, CRLF, bilingual clause locations")
