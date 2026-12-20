# Does a change of measurement change the answer?

A route test and an equipment test each have three ordered grades. A licence requires the middle grade on each test. An author proposes using the mean instead. Would that depend on the numbers printed next to the grades?

| Test scores | Minimum | Each clears it | Mean clears it |
| --- | ---: | --- | --- |
| Low = 1, high = 3 | 2 | No | Yes |
| Low = 10, high = 40 | 30 | No | No |

The codes changed, the order stayed fixed, and both encodings pass Law's [type checker](../../docs/types.md). With **only the ordering** promised, assuming meaningful gaps between marks needs justification. If the numbers are points awarded by a scoring rule, changing the gaps might itself amend the rule. The author decides which transformations are legitimate.

## Try the two encodings

From the repository root, use the same [criteria](criteria.law) with [short](short.parts) and [spaced](spaced.parts) grade codes.

```sh
lake build law
d=experiments/invariance
lake env lean --run "$d/Check.lean" "$d/short.parts" "$d/spaced.parts" qualifies sufficient --ordinal grade
lake env lean --run "$d/Check.lean" "$d/short.parts" "$d/spaced.parts" by_average --ordinal grade
```

The first comparison checks the final decision and the qualifying grades themselves. All seven output cells agree across all nine pairs of grades. The second comparison finds two changes, one for each way to distribute the lowest and highest marks. It exits with code 2 and shows one pair of records.

## Move an origin, a duration and a price together

Compare [typed delivery](../../examples/typed/delivery.law) with the [same charges in cents and half-days](delivery.law). The new clock reads 5 ticks at the old day zero. Each day lasts two ticks.

```sh
lake env lean --run "$d/Check.lean" examples/typed/delivery.law "$d/delivery.law" owes \
  --scale day tick 2 --shift day 5 --scale crown cent 100
```

| Coordinate | Old | New | Rule |
| --- | ---: | ---: | --- |
| Starting day | 1 | 7 | Multiply by 2 and add 5 |
| Grace period | 1 | 2 | Multiply by 2 |
| Price per time unit | 5 | 250 | Multiply by 100 and divide by 2 |
| Charge for delivery on day 3 | 10 | 1000 | Multiply by 100 |

All twelve output cells agree across both records. `owes(Ada,Bo,Box,10)` corresponds to `owes(Ada,Bo,Box,1000)`. The time origin moves **points** only. Translating a point leaves durations unchanged. A statutory date must still denote the same instant, so its written value may need changing. The tool runs each book's own formulas. An unconverted literal inside a rule can produce a counterexample even if every declared roster matches.

## Apply it to another book

```text
Check.lean LEFT RIGHT OUTPUT ... [--ordinal AXIS] [--scale OLD NEW FACTOR] [--shift OLD OFFSET] [--json]
```

Pass two `.law` or `.parts` files and at least one transformation. Specify **axis names**, as in `unit Balance = currency`, and whole output relations. Combine flags as needed.

- `--ordinal grade` pairs the smallest source grade with the smallest target grade and so on. This gives **one** strictly increasing map over the union of the rosters on that axis, including any separate threshold column. The map has to match every roster. Only simple quantity units qualify here. Inline literals outside these rosters are checked only through their effects on admission and selected answers. Give an important cutoff its own roster on the same axis, as in [the licence test](criteria.law).
- `--scale crown cent 100` changes the base unit and multiplies values by a positive factor. Products and denominators follow their declared dimensions. Distinct axes must remain distinct.
- `--shift day 5` adds an offset to points after scaling. Give the source axis and an offset in the target unit. Factors and offsets accept exact ratios, so the reverse clock conversion is `--scale tick day 1/2 --shift tick -5/2`. The final values must be nonnegative integers. The checker never rounds.
- Unmentioned axes, entity names and identifiers stay fixed. Reordering a declaration is harmless. Adding a value to a roster changes the universe and requires a separate comparison.

The [checker](Check.lean) requires matching domain names, role aliases, input signatures and selected output signatures. It aligns every argument via its underlying carrier. A numeric identifier of kind `Entity` stays fixed even if it looks like a price. It uses `Model.enumerate` to run both books with their original assumptions, all provisions enabled and full input tables. Two records correspond if the true and false input rows match after conversion. Finding names, their polarity and the ordering of declarations need not agree.

For each shared record it checks every selected tuple against its converted counterpart. An input record possible on one side only is reported separately. Counts are of distinct input tables. If one input table allows different selected answers within a book, the experiment cannot attribute the difference to conversion. It asks for the hidden distinctions, such as provider replies, to be made explicit as inputs.

Exit 0 means records and answers agree. Exit 2 means lost or gained records or changed answers. Exit 1 covers invalid transformations, incompatible interfaces, ambiguous results, malformed inputs and evaluation limits. `--json` gives the counts and one witness per nonempty difference. Witnesses list positive facts and selected positive outputs. The checked rosters determine the negative rows.

## Checks and limits

```sh
python3 -B experiments/invariance/check.py
```

[The checks](check.py) calculate the nine grade outcomes independently, replay a changed pair, narrow admission without changing common outcomes, break a price calculation by moving only one occurrence of the time origin, and test invalid conversions and hidden provider replies. They also convert the [joint account and its exact share library](../../cases/survivorship/split.parts) to cents and back. All 22 selected cells agree in the three admitted records.

This comparison covers the supplied finite rosters and the particular recoding. It can expose a failure of invariance. Agreement leaves other recodings, unobserved cases, different grounds and the legal appropriateness of a scale open. Since the books are supplied independently, attributing a difference to a particular edit requires inspecting that edit. The grade example shares its rule file to isolate the coding change. Check each assembly's own contracts separately with `law verify`.

The code runs with the reference evaluator and its [enumeration limits](../../docs/scale.md), including the joint cost of reading all input cells. The correspondence and comparison are tested Lean programs. For related tests on identity, see the [name exchange experiment](../symmetry/README.md).
