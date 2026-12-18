# A dated period with a supplied calendar

[Nullity](../../cases/uk-nullity/dated.parts) uses the marriage and institution dates. [Amendment](../../cases/us-amendment/dated.parts) uses submission and the crossing of the threshold in the selected mode. Each binds [calendar.window@1](../../library/time/window.law). These illustrative readings include both endpoints. A book can choose `period.until` for a final date excluded from the period.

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
- The calendar provider supplies at most one endpoint per start. The [contract](../../library/time/window.contract) checks coherence and the relationship between inclusive and exclusive comparisons on the finite rosters. It cannot check whether a provider applied the intended convention. The tests regenerate the client tables and compare the rows, including the one-day extension in the legislative record.
- The book supplies the event roles and asks the library for a comparison. A missing event awaits the book's coverage decision. A missing calendar entry leaves a provider answer keyed by the start date and the comparison being requested. Check the contract too. It rejects competing endpoints and endpoints before their start.
- The calculation has no rule for suspension, interruption, local time of day or which agency's opening schedule governs. Those require more information about the events and the source.
