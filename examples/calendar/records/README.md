# Can a timing assessment stand in for a filing date?

The [nullity example](../../../cases/uk-nullity/REVIEW.md) accepts a judgment that proceedings began in time. Its [dated version](../../../cases/uk-nullity/dated.parts) takes the marriage and filing dates and uses a calendar. In this sample, **the two descriptions give the same decision on every matched pair**. Knowing that decision and the assessment still leaves the day of filing open.

The [manifest](compare.parts) loads the original rules twice. One copy is named `assessed`. The other uses the existing dated assembly. Both concern a single marriage on 1 March 2019 and the same pleaded ground. The question is whether an order is available in these models. It says nothing about an order actually being made.

## Decide which records describe the same case

The [sample](sample.law) gives four combinations of the timing assessment and leave. There are five files on the dated side. The only one with leave is a late filing. This restriction describes the sample.

| Timely assessment | Leave | Matching files, with the same leave | Order available |
| --- | --- | --- | --- |
| Yes | No | 28 February and 1 March 2022 | Yes |
| No | No | 2 March 2022 | No |
| No | Yes | 2 March 2022 | Yes |
| Yes | Yes | None | No comparison |

A file with no filing date has no partner. The dated order still depends on the missing assessment. An absent date supplies no evidence that filing was late.

The two copies receive independent findings. [`paired()`](match.law) selects four of the 20 combinations, using the dates and the two entries about leave. It never consults either order or the period calculation under test. Keeping this relation separate from `assume` lets the book identify unmatched records in both directions.

- Fix the assessment and search for a file with `across some record matching (assessed.within_three_years(), assessed.leave()) (paired())`.
- Fix the file and vary only the two assessment inputs with `across some (assessed.within_three_years(), assessed.leave()) (paired())`.
- Ask whether the same assessment fits the anniversary and another day. `hidden_anniversary()` finds the first row of the table.

## Run the checks

From the repository root after `lake build law`, run

```sh
law=.lake/build/bin/law
d=examples/calendar/records
book="$d/compare.parts"
"$law" verify "$book"
"$law" verify "$book" "$d/orders.contract" --expect "$d/orders.json"
for question in paired unmatched_assessment unmatched_file differs hidden_anniversary; do
  "$law" ask "$book" "$question()"
done
node "$d/check.cjs"
```

The first verification runs the calendar library’s checks. The second checks [two properties](orders.contract) against a [reviewed inventory](orders.json). `overlap()` requires at least one pair. `same_order()` requires agreement on all paired records. If no pair exists, the second property alone would pass.

## Change the cutoff

This test copy excludes the anniversary. Keep the correspondence fixed.

```sh
work=$(mktemp -d)
"$law" source "$book" > "$work/original.law"
sed 's/period.through(m, p)/period.until(m, p)/' "$work/original.law" > "$work/earlier.law"
"$law" why "$work/earlier.law" 'differs()'
"$law" verify "$work/earlier.law" "$d/orders.contract" --expect "$d/orders.json" || test "$?" = 2
```

The timely assessment without leave still permits an order. The file dated 1 March now gives the opposite answer. The counterexample names both records.

The [independent test](check.cjs) also moves that file to the **late** assessment without leave. The two properties pass again. The same records on each side have partners and there are still four pairs. Only the identity of one pair has changed. The test checks every pair against the reviewed table, including the match lost and the one gained. It also removes all pairs and checks the failure of `overlap()`.

Both descriptions, their correspondence and the coverage questions are ordinary Law. Node supplies the independent table, temporary changes and [program replay](../../../checks/snapshot.cjs). It checks both replies for the missing date without counting them as two files. The two rosters are finite, all other facts are held fixed, and the comparison assumes the stated meaning of a timely assessment. A new roster or interpretation needs a fresh review of the matches.
