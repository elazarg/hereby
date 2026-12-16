"""Directed positions and their independent grounds, evaluated over possible facts."""
from dataclasses import dataclass
from itertools import product
from typing import Callable, Iterable, Mapping

Facts = Mapping[str, object]


@dataclass(frozen=True)
class Position:
    kind: str
    holder: str
    counterpart: str
    content: str


@dataclass(frozen=True)
class Rule:
    source: str
    requires: Callable[[Facts], bool]
    conclusion: Position


def derive(rules: Iterable[Rule], facts: Facts) -> dict[Position, set[str]]:
    """Preserve all supporting grounds. Missing support implies no conclusion."""
    result: dict[Position, set[str]] = {}
    for rule in rules:
        if rule.requires(facts):
            result.setdefault(rule.conclusion, set()).add(rule.source)
    return result


def completions(evidence: Mapping[str, Iterable[object]],
                feasible: Callable[[Facts], bool] = lambda _: True):
    """One assignment per case, shared by every rule. Empty evidence domains fail."""
    found = False
    for values in product(*evidence.values()):
        facts = dict(zip(evidence, values))
        if feasible(facts):
            found = True
            yield facts
    if not found:
        raise ValueError("inconsistent evidence")


# New York UCC §2-209(5), restricted to the retraction route in the brief.
def obstacles(actor: str) -> tuple[Position, list[Rule]]:
    other = {"buyer": "seller", "seller": "buyer"}[actor]
    blocked = Position("ineffective attempt", actor, other, "retract buyer's waiver")
    return blocked, [
        Rule("actor", lambda f: actor != "buyer", blocked),
        Rule("receipt", lambda f: f["as_of"] < f["received"], blocked),
        Rule("reasonable", lambda f: not f["reasonable"], blocked),
        Rule("reliance", lambda f: f["change"] and f["unjust"], blocked),
    ]


def judgments(value):
    return (False, True) if value is None else (value,)


def solve(actor, reasonable, change, unjust):
    blocked, rules = obstacles(actor)
    evidence = {
        "received": (3,),
        "reasonable": judgments(reasonable),
        "change": (change,),
        "unjust": judgments(unjust) if change else (False,),
    }
    # Closed list of obstacles for this route only. Keep the same facts at both times.
    pairs = [
        tuple(frozenset(derive(rules, dict(facts, as_of=t)).get(blocked, ()))
              for t in (2, 4))
        for facts in completions(evidence)
    ]
    return tuple(frozenset(column) for column in zip(*pairs))
