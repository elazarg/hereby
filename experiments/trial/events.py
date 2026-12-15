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
