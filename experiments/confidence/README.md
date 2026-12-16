# How likely is the outcome?

Nobody has measured the East gate yet. The tide table says it is deep one day in three. Ira's notes have matched the later measurement four times in five, and so have Mo's. The convoy leaves only when a deep gate has at least 3/4 of the weight.

| What is on file | Weight, deep to shallow | Share for deep | At least 3/4 |
|---|---:|---:|---|
| Nothing | 5 to 10 | 1/3 | No |
| Ira says clear | 4 to 2 | 2/3 | No |
| Ira and Mo say clear, each from their own look | 16 to 2 | 8/9 | Yes |
| Ira says clear and Mo copies Ira | 20 to 10 | 2/3 | No |
| Ira says clear, Mo says blocked | 4 to 8 | 1/3 | No |

**A second note counts only as far as it is independent of the first.** In rows three and four Mo alone is exactly as reliable. Mo affirms a deep gate four times in five under both tables. The tables differ in how Mo's note depends on Ira's, and the decision changes. A confidence attached to each note could not tell them apart.

The rules come unchanged from the [Passage book](../reports/passage.book). Each combination of depth and notes is an ordinary reading. The book runs once per reading. Weights and observations select and count readings afterwards.

## An unsettled policy gives a range

Passage has two policies. One follows a measurement whenever there is one. The other accepts only unopposed evidence. After Ira's note, in the readings where the gate turns out shallow, a report and a measurement disagree. The second policy settles nothing there.

| Question after Ira's note | Share |
|---|---:|
| `priority.accepted` | 2/3 |
| `passage.conflicting evidence` | 1/3 |
| `available` | 2/3 to 1 |
| `unavailable` | 0 to 1/3 |

The lower bound is the weight of readings that support the result. The upper bound leaves out only the readings that settle its absence. “More than half” is already decided for `available`. “At least 3/4” stays open. This is the [roster tally](../quantification/README.md) with weights in place of members.

One further question runs on the same four evaluations with six tables of weights. A single note falls short for a record of 5 to 8 in 10 and reaches 3/4 at 9 and 10.

## Each element, or the whole claim?

In [Release](release.book) a keeper is liable for releasing a parcel while knowing the claimant was not its owner. The ledger gives the release three chances in five. The assessment of what Bo knew is also three in five.

| How knowledge relates to the release | Released | Knew | Both | Claim more likely than not |
|---|---:|---:|---:|---|
| Unrelated | 3/5 | 3/5 | 9/25 | No |
| Only a keeper who knew would release | 3/5 | 3/5 | 3/5 | Yes |
| A keeper who knew would mostly refuse | 3/5 | 3/5 | 1/5 | No |

Each element is more likely than not in every row. A standard applied to the elements one at a time finds Bo liable three times. A standard applied to the claim does so once. The book already separates the two questions. `release shown` and `knowledge shown` are results for each element. `liable` joins them inside a reading. The author chooses where the threshold goes, as with [every and some](../../README.md#how-the-rule-says-that) in the market example.

```sh
./lawbook run experiments/confidence/release.book
```

## What a weight means

A [weight](../../Law/Weights.lean) is a repeat count for a reading. Weights are natural numbers and only their proportions matter. Learning something removes the readings where it fails. A threshold compares two products. Nothing is normalized or divided.

| Statement | Theorem |
|---|---|
| A weighted family has the existing tally of its expansion into repeated readings | `tally_expand` |
| More than half of the weight is the listed majority | `Threshold.majority` |
| A decisive answer survives any later resolution of the unsettled weight | `Threshold.sound` |
| Seven to three and seventy to thirty decide alike | `Threshold.scale` |
| Two identical readings count as one with their combined weight | `split` |
| An observation restricts the family, and two observations commute | `mass_given`, `given_comm` |
| A new variable whose table has one total per row leaves earlier shares alone | `extend_mass` |

A [majority over listed readings](../../docs/DESIGN.md#what-trial-11-changed) changes when an account is listed twice. With weights the author states the unit of counting, and `split` shows that listing and adding agree.

A model is a list of named variables. Each has a source, optional parents and a table of weights. `check` refuses a table whose rows have different totals, because that table would shift an earlier share while appearing only to add a report. It also refuses a parent declared later, a missing row and a weight with no stated source. The theorem covers the combinator. The connection from `check` to its hypothesis is tested here and remains unproved.

**The book decides what can be observed.** An observation in the Passage tests is a ground the book found, such as an admitted and unwithdrawn note N1 behind `affirmation`. Mo is posted at the West gate and Ira is not. The same note about West moves the share to 2/3 when Mo files it and cannot be observed when Ira does. An observation that no reading satisfies is an error. The same holds for a zero denominator. A pending reading blocks the family, as it does for a count.

## Replay

```sh
lake build Law.Weights Law.Hebrew Law.Quantification
lake env lean --run experiments/confidence/Check.lean
```

[The check](Check.lean) compares each updated share in the first table with Bayes' rule computed separately in exact rationals. It verifies that adding Mo leaves the prior at 1/3 under both tables and that Mo's own record is the same in both. It checks all three Release tables for equal element shares. On ten questions about the listed readings of Passage and Release, unit weights give the same answer as `more than half of the listed readings support`.

## Limits

* **No book syntax.** Models, observations and thresholds are Lean values in the check. `lawbook` cannot ask a weighted question, and a book cannot state a weight.
* **The numbers are inputs.** Nothing here assesses whether four in five is right or whether two scouts looked independently. Rows three and four differ only in that assumption.
* **Every combination is enumerated.** Three two-valued variables give eight readings. There is no compact inference, no sampling and no continuous quantity.
* **A hand-written list needs care.** Generated readings are exclusive and cover the model. For readings an author lists and weights by name, nothing checks either property.
* **Withdrawal is unmodeled.** The book gives a withdrawn note no position. Whether the withdrawal itself is informative would need its own variable.
* **One kind of uncertainty.** Competing interpretations of a rule stay an unweighted list, and an actor's choice stays a choice. This experiment does not nest a share inside either.
* **No legal standard is asserted.** The Release table shows that placement matters. Which placement a particular standard of proof requires is a question about that standard.
