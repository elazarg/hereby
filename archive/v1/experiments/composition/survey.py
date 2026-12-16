"""Compare keyed clause extraction on the original books and live examples."""
from collections import Counter
from pathlib import Path
import argparse
import csv
import json
import subprocess
import sys


def survey(detail=False):
    corpus = sorted(Path("trials/23").glob("*/*.book"))
    examples = sorted(Path("examples").rglob("*.book"))
    if len(corpus) != 73:
        raise ValueError("expected 73 original books")
    subprocess.run(["sha256sum", "--check", "--quiet", "trials/23/corpus.sha256"], check=True)
    files = corpus + examples
    result = subprocess.run(["lake", "env", "lean", "--run", "experiments/composition/Survey.lean",
                             *files], text=True, stdout=subprocess.PIPE)
    if result.returncode:
        print(result.stdout[-500:])
        result.check_returncode()
    rows = [json.loads(line) for line in result.stdout.splitlines()]
    if len(rows) != len(files):
        raise ValueError("incomplete survey")
    if detail:
        writer = csv.DictWriter(sys.stdout, fieldnames=["book", *sorted(rows[0])])
        writer.writeheader()
        for file, row in zip(files, rows):
            writer.writerow({"book": file, **row})
        return
    for name, group in [("trial", rows[:len(corpus)]), ("live", rows[len(corpus):])]:
        totals, books = Counter(), Counter()
        for row in group:
            totals.update(row)
            books.update(k for k, n in row.items() if n)
        print(f"{name} · {len(group)} books")
        for key in sorted(totals):
            print(f"  {key:<16} {totals[key]:5d} in {books[key]:2d} books")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--detail", action="store_true", help="write one CSV row per book")
    survey(parser.parse_args().detail)
