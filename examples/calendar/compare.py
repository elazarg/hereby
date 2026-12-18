"""Cross-check calendar.window@1 with SQLite's own Gregorian calculation."""
import argparse
import json
import sqlite3
from dataclasses import dataclass, asdict
from datetime import date
from functools import lru_cache
from pathlib import Path
from subprocess import run
from tempfile import TemporaryDirectory

from civil import table

ROOT = Path(__file__).resolve().parents[2]
LAW = ROOT / ".lake/build/bin/law"
LIB = ROOT / "library/time/window.lib"


@dataclass(frozen=True, order=True)
class Case:
    start: str
    observed: str
    years: int
    leap: str

    def iso(self):
        def convert(d):
            return d[:4] + "-" + d[4:6] + "-" + d[6:]
        return convert(self.start), convert(self.observed), self.years, {"feb28":"floor", "mar1":"ceiling"}[self.leap]

    @classmethod
    def from_sql(cls, start, observed, years, modifier):
        def compact(d):
            return date.fromisoformat(d).isoformat().replace("-", "")
        return cls(compact(start), compact(observed), years, {"floor":"feb28", "ceiling":"mar1"}[modifier])


# Chosen before either calculation. Include reversed order, exact starts,
# deadlines on either side of leap days, an ordinary century and a leap century.
CASES = tuple(Case(start, obs, years, leap)
              for start, years, dates in [
                  ("20190301", 3, "20190228 20190301 20220228 20220301 20220302"),
                  ("19171218", 7, "19241217 19241218 19241219"),
                  ("20200229", 3, "20230227 20230228 20230301 20230302"),
                  ("20960229", 4, "21000227 21000228 21000301 21000302"),
                  ("19960229", 4, "20000228 20000229 20000301")]
              for obs in dates.split() for leap in ("feb28", "mar1"))


@lru_cache(maxsize=None)
def formal(case, missing=False):
    """Query the imported library. A coverage key means no comparable answer."""
    with TemporaryDirectory() as tmp:
        book = Path(tmp) / "test.law"
        manifest = Path(tmp) / "test.parts"
        roster = ", ".join(sorted({case.start, case.observed}))
        book.write_text(f"type Date = {roster}\npoint Date = yyyymmdd\n" +
                        table([case.start], case.years, case.leap, {} if missing else None))
        manifest.write_text(f"""book test.law
use {LIB} as period expect calendar.window@1
bind period.Date Date
bind period.Cutoff Cutoff
bind period.endpoint anniversary
""")
        target = f"period.through({case.start}, {case.observed})"
        result = run([LAW, "ask", manifest, target, "--full-json"], check=True,
                     text=True, capture_output=True)
        data = json.loads(result.stdout)
        if data["target"] != target or data["domain"] is not True:
            raise ValueError("unexpected query or restricted domain")
        answer = data["condition"]
        if type(answer) is bool:
            return answer
        expected = {"key": f"period.identified({case.start})", "subject": target}
        if answer == {"provider": expected, "no": False, "yes": True}:
            return None
        raise ValueError(f"unexpected open answer {answer}")


QUERY = """
WITH period AS (
  SELECT date(:start, '+' || :years || ' years', :modifier) AS last
)
SELECT last, CASE WHEN :exclusive THEN :observed >= :start AND :observed < last
                  ELSE :observed BETWEEN :start AND last END
FROM period
"""


def external(db, row, exclusive=False):
    start, observed, years, modifier = row
    last, result = db.execute(QUERY, dict(start=start, observed=observed, years=years,
                                        modifier=modifier, exclusive=exclusive)).fetchone()
    if last is None or result not in (0, 1):
        raise RuntimeError("SQLite must support floor and ceiling date modifiers")
    return bool(result)


def compare(db, variant, check_records=False):
    def withheld(c):
        return (variant == "disjoint" and c.years == 4) or (variant == "missing" and c.start == "20200229")
    def omitted(c):
        return (variant == "disjoint" and c.years != 4) or (variant == "missing" and c.start == "19171218")
    rows = [c.iso() for c in CASES]
    if len(set(CASES)) != len(CASES) or [Case.from_sql(*r) for r in rows] != list(CASES):
        raise ValueError("record correspondence is not one-to-one")
    left = {c: formal(c, withheld(c)) for c in CASES}
    right = {Case.from_sql(*r): external(db, r, variant == "exclusive")
             for r in rows if not omitted(Case.from_sql(*r))}
    counts = dict(shared=0, lawOnly=0, sqlOnly=0, neither=0, changed=0)
    examples = {}
    for c in CASES:
        l, r = left[c], right.get(c)
        if check_records:
            check_record(variant, c, l, r)
        if l is None or r is None:
            kind = "neither" if l is r else "sqlOnly" if l is None else "lawOnly"
        else:
            counts["shared"] += 1
            if l == r:
                continue
            kind = "changed"
        counts[kind] += 1
        if kind not in examples:
            # Recompute each reported difference, including missing observations.
            again = formal.__wrapped__(c, withheld(c))
            other = None if omitted(c) else external(db, c.iso(), variant == "exclusive")
            if (again, other) != (l, r):
                raise ValueError("example did not replay")
            examples[kind] = dict(case=asdict(c), law=l, sql=r)
    status = ("no overlap" if not counts["shared"] else "different" if counts["changed"]
              else "partial agreement" if counts["shared"] < len(CASES) else "agreement")
    return dict(variant=variant, status=status, counts=counts, examples=examples)


# Independently written fixture expectations. Neither implementation sees
# these dates. Equal counts can conceal the wrong cases or a reversed change.
CUTOFFS = {
    ("20190301", 3): ("20220301", "20220301"),
    ("19171218", 7): ("19241218", "19241218"),
    ("20200229", 3): ("20230228", "20230301"),
    ("20960229", 4): ("21000228", "21000301"),
    ("19960229", 4): ("20000229", "20000229"),
}


def check_record(variant, c, left, right):
    end = CUTOFFS[c.start, c.years][("feb28", "mar1").index(c.leap)]
    expected = c.start <= c.observed <= end
    want_left, want_right = expected, expected
    if variant == "exclusive" and c.observed == end:
        want_right = False
    elif variant == "missing":
        if c.start == "20200229":
            want_left = None
        if c.start == "19171218":
            want_right = None
    elif variant == "disjoint":
        if c.start in ("19960229", "20960229"):
            want_left = None
        else:
            want_right = None
    if left is not want_left or right is not want_right:
        raise AssertionError((variant, c, (left, right), "expected", (want_left, want_right)))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("variant", nargs="?", default="baseline",
                        choices=["baseline", "exclusive", "missing", "disjoint"])
    parser.add_argument("--check", action="store_true", help="exercise all four comparisons")
    args = parser.parse_args()
    db = sqlite3.connect(":memory:")
    try:
        if not args.check:
            result = compare(db, args.variant)
            print(json.dumps(result, indent=2))
            return int(result["status"] != "agreement")
        for variant, status, counts in [
            ("baseline", "agreement", (38,0,0,0,0)),
            ("exclusive", "different", (38,0,0,0,10)),
            ("missing", "partial agreement", (24,6,8,0,0)),
            ("disjoint", "no overlap", (0,24,14,0,0)),
        ]:
            result = compare(db, variant, check_records=True)
            if result["status"] != status or tuple(result["counts"].values()) != counts:
                raise AssertionError(result)
            print(variant, status, result["counts"])
    finally:
        db.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
