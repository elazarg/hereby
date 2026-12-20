"""Extend the interview with a named panel procedure and a larger roster."""
from pathlib import Path

if __package__:
    from .questions import experiments, show_design
else:
    from questions import experiments, show_design

HERE = Path(__file__).resolve().parent
QUESTION = "finder.unmet(לוי,ארנק)"
PERSON = "by_person()"
TALLY = "by_tally()"
PANEL = "majority on unmet"

# One ballot for each named profile. The electorate stays fixed across cases.
VOTERS = [(("presumption", p), ("return", r))
          for p, r in [("all", "one"), ("one", "all"), ("all", "all")]]


def trial(third):
    book = HERE / ("third.parts" if third else "wallet.parts")
    cases, skipped = experiments(book, QUESTION, [PERSON, TALLY])
    columns = []
    for facts, answers in cases:
        result = sum(answers[profile] for profile in VOTERS) >= 2
        columns.append((dict(third=third, **facts), {**answers, PANEL: result}))
    return columns, skipped


if __name__ == "__main__":
    combined = []
    excluded = 0
    for third in (False, True):
        cases, skipped = trial(third)
        differences = sum(col[TALLY] != col[PANEL] for _, col in cases)
        print(f"{2 + third} owners · tally and panel differ on {differences} of {len(cases)} cases")
        combined.extend(cases)
        excluded += skipped
    show_design(combined, excluded)
