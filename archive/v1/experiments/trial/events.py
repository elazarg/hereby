"""Interpret ordered histories under a common reading for each family of cases."""

from collections.abc import Callable, Hashable, Iterable, Mapping
from dataclasses import dataclass
from typing import Generic, TypeVar


Reading = TypeVar("Reading", bound=Hashable)
State = TypeVar("State")
Event = TypeVar("Event")
Answer = TypeVar("Answer")


@dataclass(frozen=True)
class Interpreter(Generic[Reading, State, Event, Answer]):
    initial: Callable[[Reading], State]
    step: Callable[[Reading, State, Event], State]
    observe: Callable[[Reading, State], Answer]

    def replay(self, reading: Reading, history: Iterable[Event]) -> Answer:
        state = self.initial(reading)
        for event in history:
            state = self.step(reading, state, event)
        return self.observe(reading, state)

    def compare(
        self, readings: Iterable[Reading], cases: Mapping[str, Iterable[Event]]
    ) -> dict[Reading, dict[str, Answer]]:
        """Keep answers from one reading together, even across counterfactuals."""
        histories = {name: tuple(case) for name, case in cases.items()}
        return {
            reading: {
                name: self.replay(reading, history)
                for name, history in histories.items()
            }
            for reading in readings
        }


# NY UCC §2-209(5), one outstanding waiver and one notice demanding performance.
@dataclass(frozen=True)
class Judgments:
    reasonable: bool
    unjust: bool


@dataclass(frozen=True)
class Send:
    actor: str


@dataclass(frozen=True)
class Receipt:
    pass


def advance(
    judgments: Judgments, obstacles: frozenset[str], event: Send | Receipt
) -> frozenset[str]:
    if isinstance(event, Receipt):
        return obstacles - {"receipt"}
    # At issue, assess all features of the notice other than its arrival.
    pending = {"receipt"}
    if event.actor != "buyer":
        pending.add("actor")
    if not judgments.reasonable:
        pending.add("reasonable")
    if judgments.unjust:
        pending.add("reliance")
    return frozenset(pending)


route = Interpreter(
    lambda _: frozenset({"receipt"}),
    advance,
    lambda _, obstacles: obstacles,
)


def alternatives(value: bool | None) -> tuple[bool, ...]:
    return (False, True) if value is None else (value,)


def solve(actor, reasonable, change, unjust):
    """Replay the two prefixes under the same completed judgments."""
    completions = (
        Judgments(r, u)
        for r in alternatives(reasonable)
        for u in alternatives(unjust if change else False)
    )
    issued = (Send(actor),)
    table = route.compare(completions, {"t2": issued, "t4": issued + (Receipt(),)})
    return tuple(frozenset(row[t] for row in table.values()) for t in ("t2", "t4"))
