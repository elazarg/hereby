# Execute one event

[Law.Steps](../../Law/Steps.lean) adds an optional Lean contract to an already checked book. There is no execution section in the text grammar. A normal `lawbook run` still evaluates the readings supplied in the file.

Use the public operations in [Check.lean](Check.lean). Run them and the independent board comparison from the project root.

```sh
lake build Law.AuditReport Law.Steps
lake env lean --run experiments/steps/Check.lean
python3 -B experiments/turns/build.py --check
```

## What changes after an act?

| Contract | Input | Result |
|---|---|---|
| Choose a listed move | Sun selects B in the opening | Moon controls the next turn, the lantern is at B and F is dark |
| Choose a listed move | Sun selects A in the opening | Rejected. The original state is still available |
| Record an event | Jo files for Cy after release | A violation and a registration, with separate grounds |
| Record the same event after amending the registration rule | Jo files for Cy after release | A violation. The registry remains empty |

The [Lantern Paths adapter](../turns/Explore.lean) names the controller, menu, outcome and each replacement source. The menu is the book's chosen admission relation. The engine assigns no priority to positive and negative action statuses. A book with competing rules needs to resolve admission explicitly. A candidate update starts with the choice role followed by the exact roles of its destination. The controller must match every available choice. A position has either choices or a single terminal result.

The [registry](registry.book) uses one event input and a set of entries. Its replacement rule keeps previous entries and adds registered filings. Removing the first clause would discard prior entries. A second filing for the same holder is a separate event in the journal even though the resulting ledger is unchanged. Each step supplies only its own event. The amendment in the test adds a release check to registration alone.

## Boundaries

* `Steps.compile` checks ordered signatures against the book. Every varying input has exactly one function, either event payload or state. State updates read the prior state. The menu and outcome cannot depend on future updates.
* `Machine.start` chooses a one-based reading. `Machine.inspect` validates a position and returns a snapshot tied to the machine. The book supplies cardinality and key constraints. An empty set clears a relation. An empty replacement for a required singleton fails.
* `Steps.step` takes the snapshot and one ground event. It validates the complete successor before returning a journal entry. `Steps.replay` starts over and checks each event in order. Every entry retains the prior and successor snapshots, event and evaluation grounds. The caller can inspect or play one step without building the graph.
* This version accepts one total stage with closed inputs and fully visible deterministic behavior. All errors use `Except String`. There is no persistence of versioned journals outside Lean, hidden information, partial admission, simultaneous choice, probabilistic outcome or automatic history compression. The [design](../../docs/semantics/steps.md) describes those open questions.
