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
