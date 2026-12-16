# From a question to a premise

[Flight](flight.book) asks whether at least two pilots have powered suits. One pilot has no reading. Can the crew launch? Replace a single charge measurement and a different conclusion follows.

| Evidence for Kite | Possible number ready | At least two | Rule that fires |
|---|---|---|---|
| Two ready, one unchecked | 2–3 | Yes | Launch |
| One ready, one below, one unchecked | 1–2 | Unresolved | Request checks |
| Two below, one unchecked | 0–1 | No | Stand down |
| Empty crew | 0 | No | Stand down |
| Four ready | 4 | Yes | None of the three. There are only three seats. |

In the first reading Ada has two grounds for crew membership. She occupies one seat. The unchecked pilot stays unchecked in all three cases.

```text
Calculations
  "powered crew" for "ship" = at least 2 "ready" over "crew" decided as "power settled"
  "crew size" for "ship", "size" = count "pilot" in "crew"
```

The optional block follows `In each reading` and precedes the register. The compiler inserts each calculation as soon as its inputs have been evaluated. Consumers are ordinary clauses.

```text
  "launch" for "ship"
    under "Pilots and seats" if "flight roster" and "powered crew"
  "stand down" for "ship"
    under "Not enough powered suits" if "power settled" and not "powered crew"
  "request checks" for "ship"
    under "Still depends on the missing readings" if not "power settled"
```

The result and its settlement evidence have the same key. A yes emits both. A no emits only the settlement evidence. An unresolved group emits neither. This makes the reason for a request observable and prevents using missing data as a refusal. Evidence for another ship cannot license a negative premise. The compiler rejects an unguarded complement. A pending register blocks downstream questions, including claims about empty groups.

## Reusing a value

The [ledger](ledger.book) has a key on receipt identity. A receipt can have several grounds. Conflicting amounts for the same receipt invalidate the reading. The [transition contract](ledger.steps) replaces the posted rows with the ledger after every event.

```text
  "current balance" for "account", "balance" = total "payment" over "receipt" in "ledger"
```

One balance per account can be bound by a rule, compared, or reduced again. An empty group produces zero. The result role comes last, after every remaining source role in source order. A total preserves the amount domain. A count uses the declared numeric result domain. Include all possible results in those finite domains. An out-of-range result rejects the evaluation or transition. A group constructed by enumerating a type cannot by itself prove that a hidden witness exists.

## Where each decision lives

* The [core](../../Law/Book/Decisions.lean) classifies evidence and evaluates a quantifier over a finite interval. The roster must be unconditional. The test has the same ordered roles and may lack coverage. Group roles are any subset. The [query](../../Law/Query.lean) and [calculation](../../Law/Book/Calculation.lean) share candidate collection and bounds. The soundness theorems address refinements of the votes. The execution tests check the connection to rules.
* [Reductions](../../Law/Relations.lean) supply the same value to a comparison or a named result. They count distinct tuples. A key makes a particular column identify one payload. Exact amounts require full coverage of the source. Missing raw cells can still cause lookup errors.
* The book chooses the roster, threshold, seats, payment identity, persistence and effect of a shortfall. A registered library evaluator remains useful for domain algorithms such as share transfers. [Steps](../steps/README.md) consumes declared results at a separate boundary.

## Reproduce

```sh
./lawbook query experiments/calculations/flight.book 'at least 2 "ready" over "crew" holding "ship" = "Kite"'
./lawbook inspect experiments/calculations/flight.book '"powered crew" for "Kite"'
./lawbook replay experiments/calculations/ledger.book experiments/calculations/ledger.steps 1 \
  '"submitted" for "A", "R1", "2"' '"submitted" for "A", "R2", "3"'
lake build Law.AuditReport Law.Explanation Law.Steps
lake env lean --run experiments/calculations/Check.lean
lake env lean --run experiments/instances/Reader.lean /tmp/calculations.html \
  experiments/calculations/flight.book experiments/calculations/ledger.book
```

In the reader, open `#1/1/14/0` and change readings. The roster panel is generated from the declaration. Open `#2/2/25/0` and expand **Contributing rows** in the successful assignment to trace the five credits to two receipts.

[Checks](Check.lean) compare nine quantifiers across 64 evidence configurations and two groups, for 1,152 agreements between questions and rule results. This is an integration test of two consumers of a shared operation. [Quantification](../quantification/Check.lean) separately checks bounds and completions. The tests also exercise registered and summarized decisions, bilingual recovery, cycles, duplicate support, invalid units and rejected events.
