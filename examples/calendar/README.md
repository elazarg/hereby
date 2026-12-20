# A dated period with a supplied calendar

[Nullity](../../cases/uk-nullity/dated.parts) uses the marriage and institution dates. [Amendment](../../cases/us-amendment/dated.parts) uses submission and the crossing of the threshold in the selected mode. Each binds [calendar.window@1](../../library/time/window.law). These illustrative readings include both endpoints. A book can choose `period.until` for a final date excluded from the period.

Can a supplied timing assessment replace the dates? The [paired records](records/README.md) compare decisions, show gaps on both sides and reveal how reclassifying a single filing can conceal a changed deadline.

The [first year](../../cases/us-amendment/first-year.law) is a separate instance of the same window. The waiting period starts at ratification and includes its last day. Commencement requires a later observation outside that period. The [test](check.py) moves that endpoint without changing the seven-year result, then removes the calendar row and checks which comparison awaits an answer. The bare rules leave the one-year comparison open. Use [assessed.parts](../../cases/us-amendment/assessed.parts) to supply a judgment about seven years while still computing the first anniversary.

The [calendar adapter](civil.py) writes a small table of anniversaries, visible in each book. It uses Python's Gregorian date operations. The book evaluates without Python once the table is supplied. The adapter accepts real eight-digit dates in years 1000 through 9999. On a leap-day start with no corresponding anniversary the caller must choose February 28 or March 1. The two published examples choose February 28. Their current start dates never require that choice.

```sh
python3 -B examples/calendar/civil.py --years 3 --leap feb28 20200229
python3 -B examples/calendar/civil.py --years 3 --leap mar1 20200229
python3 -B examples/calendar/check.py
.lake/build/bin/law verify cases/us-amendment/ratifications.parts
```

For an optional adjustment supply `--roll FILE` with one line per calendar date, such as `20230228 closed` or `20230301 open`. This convention moves forward to the first explicitly open day, starting with the nominal anniversary. A gap stops the search even if the schedule lists an open day later. The adapter assumes no weekend pattern. These two source books use unadjusted anniversaries.

## Who promises what?

- The record names possible event dates. The calendar can return a cutoff outside that roster. Both types use the `yyyymmdd` point axis for ordering. Elapsed days need a different axis.
- The calendar provider supplies at most one endpoint per start. The [contract](../../library/time/window.contract) checks coherence and the relationship between inclusive and exclusive comparisons on the finite rosters. It cannot check whether a provider applied the intended convention. The tests regenerate the client tables and compare the rows, including both calendar rows for the additional observation date in the legislative record.
- The book supplies the event roles and asks the library for a comparison. A missing event awaits the book's coverage decision. A missing calendar entry leaves a provider answer keyed by the start date and the comparison being requested. Check the contract too. It rejects competing endpoints and endpoints before their start.
- The calculation has no rule for suspension, interruption, local time of day or which agency's opening schedule governs. Those require more information about the events and the source.

## An independent calculation

The [comparison](compare.py) asks whether an observation date falls in the inclusive period. The left side uses generated calendar rows and the ordinary imported Law rules. The right side gives SQLite ISO dates, a year increment and an explicit `floor` or `ceiling` modifier. SQLite computes its own endpoint and the range test in memory. No client receives the other's endpoint. The modifier choices are checked empirically on this roster. Use Python with a SQLite build supporting those date modifiers.

```sh
python3 -B examples/calendar/compare.py
python3 -B examples/calendar/compare.py exclusive
python3 -B examples/calendar/compare.py missing
python3 -B examples/calendar/compare.py disjoint
python3 -B examples/calendar/compare.py --check
```

There are 38 records. Each key consists of the start, the observation, the number of years and the leap-day convention. The adapter maps each date and convention in both directions and checks that the cases stay distinct. The pilot compares only the Boolean result and availability. It makes no claim about shared reasons, procedure, holiday adjustments or the legal reading of a deadline.

The baseline should agree. The three deliberate changes return a nonzero status and JSON with a replayed example for each kind of difference. An exclusive endpoint should change ten answers. Removing calendar coverage on one side and inputs on the other leaves 24 shared cases, six only in Law and eight only in SQL. Two disjoint nonempty sets give no comparison. A null result means the side lacks an answer. Use `--check` for a single regression command that expects these differences.

The regression compares individual records with a separately written list of expected cutoffs. This matters because delaying an inclusive deadline by one day also changes ten answers. It changes the wrong dates in the opposite direction.
