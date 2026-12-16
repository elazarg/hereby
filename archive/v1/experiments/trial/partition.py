"""Find the smallest extra distinctions a new question requires on a finite domain."""
from collections import defaultdict


def refine(cases, report, question):
    """Return old and refined class counts plus a witness per split report."""
    groups = defaultdict(dict)
    for case in cases:
        groups[report(case)].setdefault(question(case), case)
    if not groups:
        raise ValueError("empty comparison domain")
    witnesses = []
    for answers in groups.values():
        if len(answers) > 1:
            first, second, *_ = answers.values()
            witnesses.append((first, second))
    return len(groups), sum(map(len, groups.values())), witnesses
