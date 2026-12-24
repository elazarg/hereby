#!/usr/bin/env python3
"""Each limit in docs/limits.md still occurs. A failure here means that the page is out of date."""
import os, pathlib, subprocess, sys

HERE = pathlib.Path(__file__).resolve().parent
LAW = os.environ.get("LAW", str(HERE.parents[1] / ".lake/build/bin/law"))
CASES = [
    ("silent", ["ask", "silent.law", "complete(sale)"], "never"),
    ("extend", ["ask", "extend.parts", "counted(Bo)"], "unknown domain Person"),
    ("two-names", ["check", "two-names.law"], "expected ("),
    ("two-counted", ["check", "two-counted.law"], "expected ("),
    ("derived", ["check", "derived.law"], "undeclared relation ground"),
    ("keys", ["verify", "keys.parts", "keys.contract"], "enumeration limit is 16"),
    ("keys, with SAT", ["--backend", "sat", "verify", "keys.parts", "keys.contract"], "no counterexample"),
    ("unconditional", ["publish", "unconditional.law", "en", "unconditional.terms", "--style", "compact"], "1 equals 1"),
    ("two-sorts", ["inspect", "two-sorts.law", "en", "two-sorts.terms", "--styles"], "each role must have one sort"),
    ("phrase", ["inspect", "phrase.law", "en", "phrase.terms", "--styles"], "unrecognized phrase there was notice"),
    ("callers", ["inspect", "callers.law", "en", "callers.terms", "--styles"], "duplicate vocabulary key"),
]
bad = 0
for name, arguments, expected in CASES:
    run = subprocess.run([LAW, *arguments], cwd=HERE, capture_output=True, text=True, timeout=60)
    if expected not in run.stdout + run.stderr:
        bad += 1
        print(f"{name}: expected {expected!r}, got {(run.stdout + run.stderr).strip()[-300:]!r}")
page = (HERE.parents[1] / "docs/limits.md").read_text()
for path in HERE.iterdir():
    if path.suffix in (".law", ".parts") and path.stem not in ("rules", "record") and path.stem not in page:
        bad += 1
        print(f"{path.name} is not mentioned in docs/limits.md")
print(f"{len(CASES)} runs, {bad} differences from the page")
sys.exit(bad > 0)
