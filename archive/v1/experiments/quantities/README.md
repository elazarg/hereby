# Which numbers justify the answer?

Change Ada's election from 45, 20, 20 to 45, 25, 20. She goes from a strict majority to exactly half. The winning threshold is absent from the input and the two totals need no domain entries.

```text
  "elected outright" for "poll", "candidate"
    under "More than half of all votes" for some "votes"
      if "received" and 2 × "votes" exceeds total "votes" over "candidate" in "received"
```

The [ballot book](ballot.book) supplies one tally per candidate per poll. On the left, `"votes"` means the current candidate's tally. On the right, the two columns are local to the aggregate. It ranges over all candidate and tally pairs in that poll. The same rule runs with thirty candidates. The policy that elects someone by strict majority belongs to this book.

## Three ways to investigate

| Book | What to change | What to look for |
|---|---|---|
| [Ballot](ballot.book) | Select Ada and step through the readings | The operands are 90 and 85, then 90 and 90, then 102 and 126. Even 51 votes can fall short. |
| [Charges](charges.book) | Keep the fee at four and change the valuation from six to seven | `3 × "fee" = 2 × "value"` compares 12 with 12, then 12 with 14. Truncating two thirds of seven would falsely accept four. |
| [Relay](relay.book) | Select Sol's jump and expand the contributing rows | Both the unlocked rule and the override justify using A. Its three units count once. In the next reading the override applies to B, so five units are available. One unit must remain after the jump. |

The inspector generates tooltips from checked roles, units and declarations. Expand **Contributing rows** below the numeric test to see the tuples in that group. A derived tuple links to its own applications. Switch to Hebrew syntax to see the same model in the other surface language. The interface retains the author's identifiers.

The [live recount example](../../examples/applicability/recount.book) uses the same arithmetic with a supplied turnout and margin. The earlier ten-vote threshold is gone. `1000 × "gap" is less than "total"` preserves the strict boundary at every positive turnout. A single turnout, a single comparison and a margin no larger than turnout are required. The book still accepts an official margin as evidence. It cannot audit the underlying count.

## What belongs in the interpreter?

* **Quantities** are finite sums of scaled roles and typed constants. The checker requires one domain, positive integer scales, canonical natural values and a source for a hidden witness. Arithmetic introduces no domain members. Repeated operands are intentional. `"x" + "x"` has one binding and two contributions.
* **Grouping** binds only the designated columns inside one relation call. The surrounding rule binds the other columns. A count reads one column. A weighted total reads an index and an amount column. Both consume a settled relation, including any view defined for it. They have the same restrictions on coverage, self-reference and rebinding.
* **Policy** stays in ordinary books and libraries. A client can filter a relation, combine multiple justifications, require one value per index, name an applicability condition or choose a different threshold. No ballot, reserve or fee operator is built in.

For fixed outer arguments, the total is the sum over each distinct amount of that amount times the number of distinct indices paired with it. The evaluator asks about every pair, including zero weights. An empty complete group totals zero. A missing answer in an open group stops evaluation. A conditionally covered relation cannot be totaled. The [inspector](../../Law/Explanation.lean) independently enumerates the supported tuples, sums their contributions individually and checks agreement with the evaluator.

Two equal payments need separate IDs to contribute twice. If the same ID has two different amounts, both tuples contribute unless the author declares a key or a single-valued column. A key prevents conflicts. `with one` also requires presence for every group. A complete relation can still be a mistaken description of the world.

## Evidence and limits

[Check.lean](Check.lean) proves that the comparison in the ballot example passes exactly when the current tally exceeds the integer half of the observed total. The proof assumes a successfully decoded natural tally. It does not establish the accuracy or completeness of the input. The tests compare indexed and exhaustive results including grounds, recover all six presentations, and exercise named imports, column scope, unknown facts, arithmetic beyond machine integers and incompatible units.

[grids.py](grids.py) reruns two [earlier stress tests](../depth/README.md) with revised copies of the original books and adds a game grid. It sends only the cases to Lean. Every observed target agreed with the separate Python calculation.

| Target | Scenarios | Supported | Earlier model | Current errors |
|---|---:|---:|---|---:|
| Outright election of Ada | 210 | 6 | 28 errors with turnout fixed at 100 | 0 |
| Permission to sell the tea | 216 | 8 | 0 with the equality supplied, 8 when withheld | 0 using the two amounts |
| Sol may jump | 144 | 72 | New test | 0 |

The first two grids reuse previously studied boundaries. The charge grid fixes the other sale conditions and tests only quantities up to the equality threshold. These are software regressions for stated modeling choices. The frozen trial files and earlier experiment results are unchanged.

A condition can compare two sums or compare a sum against one grouped total on the right. Ratios use exact cross multiplication by constants. There is no implicit rounding, conversion between units, multiplication of unknowns, comparison of two independent groups or generation of new numeric facts. One total examines at most 65,536 candidate pairs per outer binding. The inspector is intended for small examples.

## Replay

From the repository root, run the following commands. The first Lean check is also in `bash experiments/check.sh`.

```sh
lake build Law.AuditReport Law.Explanation
lake env lean --run experiments/quantities/Check.lean
lake env python3 -B experiments/quantities/grids.py
python3 -B experiments/applicability/cases.py
lake env lean --run experiments/instances/Reader.lean /tmp/quantities.html experiments/quantities/{ballot,charges,relay}.book
```

Open the resulting page at `#1/1/1/0` for Ada, `#2/1/1/0` for the fee comparison or `#3/1/13/0` for Sol.
