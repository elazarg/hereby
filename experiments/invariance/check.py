"""Exercise the external measurement audit through Law's actual book readers."""
from itertools import product
import json
from pathlib import Path
import re
from subprocess import run
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
LAW = ROOT / ".lake/build/bin/law"
CHECK = ["lake", "env", "lean", "-DautoImplicit=false", "-DwarningAsError=true",
         "--run", HERE / "Check.lean"]


def compare(*args, invalid=None, matched=0, changed=0, lost=0, gained=0):
    reply = run([*CHECK, *args, "--json"], cwd=ROOT, text=True, capture_output=True, timeout=60)
    if invalid:
        assert reply.returncode == 1 and invalid in reply.stderr, (args, reply)
        return
    assert reply.returncode == (2 if changed + lost + gained else 0), (args, reply)
    result = json.loads(reply.stdout)
    for key, count in [("matched", matched), ("changed", changed), ("lost", lost), ("gained", gained)]:
        assert result[key] == count, (args, key, count, result)
    for key, count in [("change", changed), ("lostExample", lost), ("gainedExample", gained)]:
        assert (result[key] is not None) == bool(count)
    return result


def source(path):
    return run([LAW, "source", path], cwd=ROOT, capture_output=True,
               text=True, check=True).stdout


def write(path, text):
    path.write_text(text, encoding="utf-8")
    return path


def ranks(folder):
    a, b = HERE / "short.parts", HERE / "spaced.parts"
    order = ["--ordinal", "grade"]
    image = {1: 10, 2: 30, 3: 40}
    pairs = list(product(image, repeat=2))
    assert all((min(x, y) >= 2) == (min(image[x], image[y]) >= 30) for x, y in pairs)
    changed = {(x, y) for x, y in pairs if (x + y >= 4) != (image[x] + image[y] >= 60)}
    assert changed == {(1, 3), (3, 1)}
    invariant = compare(a, b, "qualifies", "sufficient", *order, matched=len(pairs))
    assert invariant["tuples"] == 7
    result = compare(a, b, "by_average", *order, matched=len(pairs), changed=len(changed))
    before, after = result["change"]

    def facts(x, y, t):
        return {f"achieved(route, {x})", f"achieved(equipment, {y})", f"minimum({t})"}

    assert any(set(before["facts"]) == facts(x, y, 2) and
               set(after["facts"]) == facts(image[x], image[y], 30) for x, y in changed)
    assert before["yes"] == ["by_average()"] and not after["yes"]
    # Mapping each roster separately would accept this misplaced cutoff.
    wrong = source(b).replace("Threshold = 30", "Threshold = 40").replace("minimum(30)", "minimum(40)")
    compare(a, write(folder / "cutoff.law", wrong), "qualifies", *order,
            invalid="incompatible roster for Threshold")
    compare(a, b, "qualifies", "--scale", "grade", "grade", "10", invalid="incompatible roster")
    # Removing one corner of the product changes admission only.
    narrow = write(folder / "narrow.law", source(b) +
                   "\nassume not achieved(@route,@10) or not achieved(@equipment,@40)\n")
    lost = compare(a, narrow, "qualifies", *order, matched=8, lost=1)
    gained = compare(narrow, a, "qualifies", *order, matched=8, gained=1)
    assert lost["lostExample"] == gained["gainedExample"]
    assert set(lost["lostExample"]["facts"]) == facts(1, 3, 2)


def delivery(folder):
    a, b = "examples/typed/delivery.law", HERE / "delivery.law"
    flags = ["--scale", "crown", "cent", "100", "--scale", "day", "tick", "2", "--shift", "day", "5"]
    result = compare(a, b, "owes", *flags, matched=2)
    assert result["tuples"] == 12
    compare(b, a, "owes", "--scale", "cent", "crown", "1/100",
            "--scale", "tick", "day", "1/2", "--shift", "tick", "-5/2", matched=2)
    # Leave the old epoch in just the price calculation. The code still typechecks.
    text = b.read_text(encoding="utf-8")
    stale = write(folder / "stale.law", text.replace("t - 7:Date", "t - 1:Date"))
    before, after = compare(a, stale, "owes", *flags, matched=2, changed=2)["change"]
    day = int(re.fullmatch(r"delivered\(Ada, Bo, Box, (\d+)\)", before["facts"][0]).group(1))
    assert day in (3, 4)
    assert before["yes"] == [f"owes(Ada, Bo, Box, {5 * (day - 1)})"]
    assert after["facts"] == [f"delivered(Ada, Bo, Box, {2 * day + 5})"]
    assert 250 * (2 * day + 5 - 1) > 1500 and not after["yes"]
    bad_rate = write(folder / "rate.law", text.replace("Rate = 250", "Rate = 500"))
    compare(a, bad_rate, "owes", *flags, invalid="incompatible roster for Rate")
    compare(a, b, "owes", "--scale", "day", "crown", "2", invalid="merges distinct axes")


def shares(folder):
    # Flatten the existing bound allocation library, changing just the unit,
    # rosters and payment. Pure factors such as '2 * a' stay untouched.
    a = "cases/survivorship/split.parts"
    renamed = source(a).replace(" = currency", " = cents")
    renamed = re.sub(r"\b(2000|2500|4000|5000|8000)\b", r"\g<1>00", renamed)
    b = write(folder / "cents.law", renamed)
    relations = ["passes", "division.share", "division.missing"]
    result = compare(a, b, *relations, "--scale", "currency", "cents", "100", matched=3)
    assert result["tuples"] == 22
    compare(b, a, *relations, "--scale", "cents", "currency", "1/100", matched=3)
    compare(a, b, *relations, "--scale", "currency", "cents", "1/3", invalid="expected a natural value")


def ambiguity(folder):
    # An omitted provider answer is independent of the recorded input cells.
    book = write(folder / "provider.law", """type Amount = 1, 2
unit Amount = crown
input covered() closed
define available(a:Amount) when covered()
  under "Conditional" if a = @1
""")
    compare(book, book, "available", "--scale", "crown", "crown", "1",
            invalid="leave multiple answers")


if __name__ == "__main__":
    with TemporaryDirectory() as folder:
        for test in (ranks, delivery, shares, ambiguity):
            test(Path(folder))
    print("Measurement · rank, time, price, exact shares, missing records and ambiguous observations.")
