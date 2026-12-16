# What can a partial count settle?

In [Crew](crew.book) the ship has three seats and needs at least two pilots. A pilot may be both assigned and a volunteer. Each pilot occupies one seat. The roster is complete. A missing suit reading leaves readiness unresolved.

```text
  "flight roster" for "ship"
    under "Two or three pilots"
      if at least 2 distinct "pilot" in "crew"
      and at most 3 distinct "pilot" in "crew"
```

A count in a clause groups by all remaining arguments. The grammar accepts `fewer than`, `at most`, `exactly`, `at least` and `more than` followed by a natural number. The column has to be complete for the operation. See the [referendum regression](../composition/Boundaries.lean) for a direct comparison of the minimum with 4, 5 or 6 exact approvals and the original four-witness version.

A question can use those same comparisons over a complete roster whose **test** is only partially covered. Every distinct tuple has one test, regardless of the number of derivations. All of its arguments are retained. The lower bound counts supported tests. The upper bound excludes only covered failures.

| Reading | Ready | At least 2 | Exactly 2 | Majority | Every | Nonempty and every |
|---|---:|---|---|---|---|---|
| Two ready, one unchecked | 2–3 of 3 | Yes | Open | Yes | Open | Open |
| One ready, one low, one unchecked | 1–2 of 3 | Open | Open | Open | No | No |
| Two low, one unchecked | 0–1 of 3 | No | No | No | No | No |
| No crew | 0 of 0 | No | No | No | Yes | No |
| Four ready | 4 of 4 | Yes | No | Yes | Yes | Yes |

The last crew is ready but exceeds capacity. The first has four grounds for membership and occupies three seats. The second refutes unanimity with a single low reading. Try the following questions individually. Exit status 2 means at least one requested answer remains pending or unresolved.

```sh
./lawbook query experiments/quantification/crew.book 'at least 2 "ready" over "crew"'
./lawbook --he query experiments/quantification/crew.book 'לא פחות מ 2 "ready" מתוך הרשימה "crew"'
./lawbook query experiments/quantification/crew.book 'every reading supports every "ready" over "crew"'
./lawbook query experiments/quantification/crew.book 'more than half of the listed readings support "flight roster" for "Kite"'
```

An outer reading question reports every intermediate answer. Its own verdict determines the exit status. The universal question here is settled by a counterexample. A pending register blocks the family before counting. A strict majority of readings requires explicitly listed readings. Generated alternatives do not supply weights.

## The same keeper or a different one?

[Watch](watch.book) has two possible assignments. First ask whether someone is always there. Then fix the keeper.

```sh
./lawbook query experiments/quantification/watch.book 'every reading supports exactly 1 "on watch" over "roster"'
./lawbook query experiments/quantification/watch.book 'every reading supports any "on watch" over "roster" holding "keeper" = "Ada"'
```

The first answer is yes and the second is no. Change `choose one` to `choose any subset`. Each person can still be on or off watch, but the new readings include both and neither. The first answer becomes no. A pair of per-person possibilities would have lost this distinction.

## Checks and limits

[Lean](../../Law/Quantification.lean) proves that a completion preserving the definite votes lies inside the bounds and that a decisive comparison agrees with every count in them. Correlations may exclude some counts inside the interval. An open result need not imply two realizable worlds. The [test](Check.lean) compares 44 questions over all 1,093 lists of zero through six three-valued answers against explicit enumeration of all independent completions. It also exercises the rule syntax, indexed evaluation, both languages, duplicate grounds, invalid uses, late errors and joint alternatives.

A question has at most one outer scope and one inner roster. Both roster and test must be declared results with the same ordered roles and stage. A roster that itself needs coverage is rejected. A missing mandatory raw input remains an evaluation error. The [semantic audit](../../docs/semantics/limits.md) discusses the remaining restrictions.

```sh
lake build Law.AuditReport Law.Explanation
lake env lean --run experiments/quantification/Check.lean
lake env lean --run experiments/instances/Reader.lean counts.html \
  experiments/quantification/crew.book experiments/quantification/crew.queries \
  experiments/identity/grants.book experiments/identity/grants.queries \
  experiments/identity/orders.book experiments/identity/orders.queries \
  experiments/quantification/watch.book experiments/quantification/watch.queries
```

In the reader, open `#1/2/5/0/2` to inspect the counterexample and `#4/1/3/0` to compare the watch assignments. The optional fifth number selects the roster question. Use the candidate buttons to inspect the corresponding ground rules.
