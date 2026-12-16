# What does the rule know?

A promise was made for bargain 1. The spinner performed bargain 2. Does the first child fall under a completed bargain? Change the performance to bargain 1 and ask again.

The [original story model](../../trials/23/fiction-tales/name-bargain.book) sees exactly the same evidence both times. It knows who promised whom and who performed. It has nowhere to put **which bargain**. No improvement to inference over that record can separate the two cases. Adding a shared role to two relations and binding it once solves the finite test in the existing language.

This is the most useful test I found for apparent understanding. **Can two situations that require opposite answers have exactly the same representation?** If so, identify what was lost. If the evidence distinguishes the cases, examine the rule that uses it. If the evidence already contains the answer to a subproblem, ask who supplied it and on what grounds.

## What ran

The current Lean implementation ran all 73 [trial 23 books](../../trials/23/CATALOG.md). All 1,033 sets of supported answers matched the frozen expectations across 549 readings and 136 book-local queries. A reading is one evidence record. A query here is one requested relation, whose answer can contain zero or many tuples.

Three further tests ask different questions.

* [Evidence edits](results/inputs.csv) measure which inputs actually influence the requested answers.
* [Rule edits](results/conditions.csv) measure which distinctions the authored examples would catch if an implementer dropped a condition.
* [Contrasts](results/contrasts.json) compare the executable rules against separate finite specifications. These deliberately extend some books beyond their declared scope.

The corpus was selected for earlier studies. It covers domestic rules, treaties, religious and traditional texts, games, protocols and fiction. It predates some current libraries. These results describe the encodings and the tested extensions. They give no population estimate, independent legal interpretation or measure of natural language comprehension.

| Corpus group | Books | Readings | Queries | Flags alone | Accepted evidence edits | Edits changing an answer |
|---|---:|---:|---:|---:|---:|---:|
| Domestic | 35 | 265 | 59 | 10 | 16,259 | 2,285 |
| Treaties | 3 | 21 | 4 | 0 | 424 | 117 |
| Texts and traditions | 20 | 140 | 33 | 6 | 9,171 | 1,131 |
| Games | 2 | 18 | 6 | 0 | 720 | 150 |
| Standards | 2 | 12 | 6 | 3 | 186 | 44 |
| Fiction | 11 | 93 | 28 | 4 | 7,712 | 1,449 |

The two game books cover particular rulings. These counts say little about whether the language can describe every move, observation and outcome in a game. For a separate reachable-state test see [Lantern Paths](../turns/README.md).

## Ten contrasts

[contrasts.py](contrasts.py) enumerates **4,741 scenarios** in ten grids. Nineteen variants give 9,016 predictions. Within each variant the driver groups identical sets of visible facts and sends one reading per group to [Lean](../../trials/23/Run.lean), 4,840 in total. The expected Boolean answer is calculated in Python from the underlying scenario. Lean sees neither the expected answer nor the hidden distinctions. Printing and rereading expanded Hebrew and compact English must recover the source model and execution trace.

For each distinct record, count the scenarios requiring yes and those requiring no. Any deterministic Boolean answer to that record gets at least the smaller count wrong. Sum those minima to get the **floor** in the table. It depends on the chosen representation, target and weighting. A zero floor only means the record contains enough information in principle. Memorizing the grid would also attain it.

| Question and finite target | Scenarios | Variant | Errors | Floor | Comparison on the same scenarios |
|---|---:|---|---:|---:|---|
| Does an offer remain open without a touch carrying intent? | 1,024 | Any touch, any intent | 180 | 180 | Same occasion required, 0 |
| Does performance match a promised bargain? | 1,024 | Any promise, any performance | 180 | 180 | Same bargain required, 0 |
| At the last observation, is Ada present and Dan absent? | 256 | Ever arrived, ever left | 48 | 48 | Dated entries and exits, 0 |
| Is notice within 48 hours of first awareness? | 155 | Any awareness | 29 | 0 | Earliest per sender and incident, 0 |
| Must reuse be refused under the tested validation rule? | 256 | Staleness withheld | 36 | 28 | Supplied staleness, 0. Measured age and lifetime, 0 |
| Does the fee equal two thirds of value? | 216 | Ratio withheld | 8 | 8 | Supplied equality, 0 |
| Does Ada have a strict majority of actual votes? | 210 | Fixed threshold of 50 | 28 | 0 | Original scope fixes turnout at 100 |
| Is there a wage violation absent acceptance by another payer? | 64 | Distinctness condition deleted | 9 | 0 | Authored rule, 0 |
| Did two distinct qualifying witnesses attend the same act? | 512 | Authored rule | 0 | 0 | Positive control with act identity |
| Do the highest applicable robot directives conflict? | 1,024 | Human harm forecasts withheld | 468 | 412 | Supplied forecasts, 0 |

**Lost identity and history.** The first two grids vary two subsets of five IDs. They share the same intersection problem with opposite polarity, so they count as one mechanism demonstrated twice. Each summary collapses 1,024 scenarios to four records. The record with both flags true stands for 961 scenarios, including 180 with disjoint sets. Chess wrongly closes the offer in those 180. The story wrongly accepts performance. In the attendance test two parties start outside and each has four presence observations. Nine summary records cannot preserve the last visit. Dating transitions lets the book find an entry with no later exit. The witness control already uses this kind of identity correctly.

**Visible evidence, wrong selection.** Awareness at hours 1 and 4 followed by notice at hour 50 passes through the second observation. The first-awareness specification rejects it. All 29 discrepancies were false positives. Adding the existing earliest-per-key operation fixes them. The ballot grid uses all ordered, untied triples from seven tallies. Its 26 false positives and two false negatives show the cost of reusing a [documented fixed denominator](../../trials/23/pacific/ballot.json) when turnout varies.

**Outsourced work.** Withholding a supplied relation here deliberately leaves its complete table empty. The engine therefore treats it as false. This stress test measures dependence on the supplier. Missing reports in an open record would call for a different treatment.

* The cache book can derive staleness locally from eight ages and eight lifetimes using ordinary comparisons, including equality at expiry. Both versions get everything right. Only one explains why a response is stale.
* The finder book gets the ratio as a proposition. With value and fee also absent, all 216 scenarios look alike. The eight positive cases disappear. A useful next test would supply the operands and check exact arithmetic such as `3 × fee = 2 × value` with compatible units.
* The robot book resolves priorities over predicted consequences. Its perfect supplied result says nothing about predicting harm from an action or omission. Those predictions need a world model or an accountable source.

## Is it just filtering flags?

[Shape.lean](Shape.lean) follows compiled rule structure, with the dependency closure computed in [run.py](run.py). Across the [136 queries](results/queries.csv), 23 combine positive or negative relation tests alone. Seven books fall entirely in this group. Of the full set, 111 use a projected witness, 58 use identity or literal tests, 36 use time, 28 use numerical comparisons and one reaches a separate calculation. These categories overlap. No query uses the count guard. The analysis includes every reachable branch and conservatively follows declared calculation dependencies. It measures available operations, even on branches that never fire.

Only two requested relations consist of one rule copying one positive input with the same ordered roles.

* [Turn back](../../trials/23/texts/entry.book) converts a request to leave into a typed obligation. A one-to-one trigger can have useful normative meaning.
* [Prompt charge or release](../../trials/23/oceania/arrest.book) follows directly from arrest for an offence. The words name a finding. This rule provides no obligated actor, clock or way to test whether either alternative discharged a duty.

Conversely, a long inference can rest on a supplied judgment. In [succession](../../trials/23/pacific/succession.book), changing `unavailable` changes requested results in 11 of 24 edits. The order of succession and the travel exception are executable. The grounds for unavailability are supplied per official and event. In the story, `promised` matters in 8 of 72 edits and `performed` in 8 of 24. Neither frequency reveals the missing bargain ID. Quotation marks alone tell us very little. A name can refer to a supplied fact, derived relation or library operation.

## What the broad sweep found

[Sweep.lean](Sweep.lean) tries every one-cell change over each reading's finite input domains. It inserts or removes a fact in a closed table, or substitutes an alternative value for a single-valued key. Fixed background is varied locally too. Every record must pass the applicable input, column and evaluation checks. A mechanically admissible edit can still describe an implausible world.

Of 39,476 attempts, 34,472 were accepted. The following outcomes are exclusive, in order of precedence.

| First observed difference | Edits |
|---|---:|
| Supported tuples for a requested relation | 5,176 |
| Only coverage changes at the requested answers, possibly with changed grounds | 0 |
| Same support and coverage, different immediate rule hits for requested results | 744 |
| Changed hits confined to other relations | 7,030 |
| Identical hits | 21,522 |

All 136 queries changed somewhere. Of 447 book-local input relations, 445 had a dependency path and 441 changed some requested support. The six exceptions show why a single sensitivity score is misleading.

* Withdrawal attempts in chess and silence in treaty acceptance have no path. These serve as negative controls.
* All 36 edits to the [voucher date](../../trials/23/pacific/voucher.book) affect internal findings. A consistent, inconsistent or missing date still yields actual performance time unless the parties override it.
* In [Venice](../../trials/23/fiction-classics/venice.book) no isolated edit to issued units or movements was admissible. Opening units had 45 admissible edits with no effect. All 5,004 rejections came from this book. A meaningful transfer test needs coordinated changes preserving the accounting constraints.

Agreement on supported tuples also leaves **92 uncovered ground targets** in 17 readings, 80 in [Wall](../../trials/23/fiction-speculative/wall.book) and 12 in [Luggnagg](../../trials/23/fiction-classics/luggnagg.book). A coverage key cannot be recovered after projection. Counting those as negative decisions would overstate what the record establishes.

## Which mistakes would the examples catch?

[Mutate.lean](Mutate.lean) deletes one explicit condition from each conjunction of at least two tests in authored clauses and performance routes, holding headings and witness declarations fixed. It leaves library internals and generated checks alone. Of 980 edits, 339 failed static checking. Of 641 executable variants, 502 changed requested support on an original reading. **139 in 52 books passed every authored comparison.**

Removing one existing positive fact at a time from the original evidence generated 3,381 accepted records and 63 rejections, leaving mandatory single-valued fields intact. Comparing the unedited and edited rules on these records exposed 87 more variants. For example, omit the treasure exception on the unknown-possessor route, then remove the known possessor from the treasure example. The edited rule now creates a spurious deposit duty.

The remaining **52 variants in 31 books** warrant investigation. Survival establishes neither equivalence nor error. The wage grid demonstrates why. Dropping the condition that the alternate payer differ from the employer survives both passes. Varying referrals and acceptances independently across three people reveals nine missed violations. The original gets all 64 right. This targeted follow-up reuses a known boundary and is outside the two-pass count.

## Priorities

1. **Expose where meaning enters.** Let readers trace a conclusion to observations, sourced decisions, local derivations and external calculations. Give each source a scope and completeness policy. A court's finding can appropriately remain sourced. A ratio deserves inspectable operands.
2. **Make identity and time easy to keep.** Reuse [commitments](../../Law/Library/Commitments.lean), [promises](../../Law/Library/Promises.lean) and [evidence policies](../evidence/README.md). Show which event or obligation joins two facts and which key survives projection. Offer a counterexample when repeated events can mix. Distinguish an unknown status from an established impediment.
3. **Extend operations where the examples demand it.** Test variable totals and exact unit-aware comparisons. Give an alternative obligation a bearer, deadline and independently testable ways to fulfill it. Keep causal forecasts and strategic choices explicit.
4. **Generate stronger tests.** Pair positive examples with identity swaps, repeat visits, boundary times, incomplete evidence and coordinated transfers. Compare coverage and grounds alongside support. Retain small counterexamples as regression tests.

## Replay

From the repository root with Python 3.10+ and the pinned Lean toolchain, run the full study and compare all five result files byte for byte.

```sh
python3 -B experiments/depth/run.py --html /tmp/depth.html
```

For just the self-contained reader from saved results, run the following command.

```sh
python3 -B experiments/depth/run.py --saved --html /tmp/depth.html
```

Open the generated HTML and switch between contrasts and books. In a book, expand an input for an example edit or a condition for its first distinguishing reading. The [book totals](results/books.csv) link the tables by book ID. The driver checks the frozen corpus hashes in both modes. Use `--write` only to replace the saved tables after reviewing a change. The study is separate from the quick live checks.
