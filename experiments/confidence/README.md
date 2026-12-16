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

## What if the judge will not give a table?

The three Release tables above each say exactly how knowledge goes with release. A judge may be willing to say much less. [Bounds](Bounds.lean) takes whatever is said and asks what holds under **every** table of weights consistent with it.

| What the judge says | Share for the claim | More likely than not |
|---|---:|---|
| Release 3/5 and knowledge 3/5 | 1/5 to 3/5 | Open |
| Each at least 9/10 | 4/5 to 1 | Yes, and both judgments are needed |
| 3/5 each, and knowledge given release at least 9/10 | 27/50 to 3/5 | Yes, and the separate assessment of knowledge is spare |
| 3/5 each, and knowledge given release at most 4/5 | 1/5 to 12/25 | No |
| Knowledge 3/5, and release 3/5 whether or not he knew | 9/25 | No |
| Knowledge 3/5, and release between 1/2 and 7/10 whether or not he knew | 3/10 to 21/50 | No |
| The claim is the likeliest of the four accounts | 1/4 to 1 | Open |
| The claim is as likely as everything else together | at least 1/2 | Open, because a tie is allowed |
| Release at most 3/5 and liability at least 7/10 | none | These two cannot both stand |

In the first row the ends of the range are the “apart” and “together” tables from the section above. Saying nothing about dependence means allowing both. In the second row no judgment about dependence is needed. In the third a single conditional judgment replaces the table. The fifth row is the “unrelated” table, reached by two judgments and no multiplication.

**The judge is asked only what the decision turns on.** With 3/5 each, the claim is more likely than not exactly when the share of knowledge among releases exceeds 5/6. One yes-or-no question about a single share replaces a table. The same calculation on Passage gives a prior. Ira's record alone leaves the gate anywhere from 0 to 1. A prior between 1/5 and 1/2 gives 1/2 to 4/5. The note is enough from a prior of 3 days in 7 and never enough at 2 in 5 or less.

**Two of the judgments above contain no number.** “Likeliest account” and “as likely as the rest” compare whole readings. They still bound the claim.

**A clash names its members.** In the last row a third judgment, that knowledge is at least 1/2, is on the list and is not blamed. A settled answer likewise reports the judgments it cannot spare.

### How many elements?

Each element can fail in its own part of the weight. With nothing known about how the elements relate, a claim that needs all of them is guaranteed only what is left.

| Elements | Each at least | Guaranteed for the claim | Each needed to guarantee half |
|---:|---:|---:|---:|
| 2 | 3/5 | 1/5 | 3/4 |
| 3 | 4/5 | 2/5 | 5/6 |
| 4 | 4/5 | 1/5 | 7/8 |
| 4 | 9/10 | 3/5 | 7/8 |

### Where the standard sits, again

| Table for knowledge | Each element | Whole claim | Likeliest single account |
|---|---|---|---|
| Unrelated | Yes | No | Yes |
| Only a keeper who knew would release | Yes | Yes | Yes |
| A keeper who knew would mostly refuse | Yes | No | No |

The third column asks whether the claim outweighs each rival account taken alone. It depends on how the accounts are divided. Tell the claim in the first row as two stories of weight 5 and 4 and it loses to a rival of weight 6. Merge the three rivals and it loses 9 to 16. A share of the total has no such dependence, by `split`.

### A judgment about a case that cannot arise

“Of the readings where he released, he knew in at least 3/5.” “Of the readings where he released, he did not know in at least 1/2.” These contradict each other. The first version of this check allowed both, by giving every reading with a release no weight. It then reported the claim refuted. Both judgments hold for free where their condition never happens.

Each judgment now records the readings it speaks of, and `standing` sorts a list into layers. `Threshold.ask` and `range` apply the layers. An answer names the judgments it rests on and the judgments set aside because the question supposes what they rule out.

| The judge says | Plain check | Layered check |
|---|---|---|
| The two judgments above, and knowledge at least 1/2 | Coherent, release has share 0, claim refuted | The two clash, and the third is not blamed |
| No release. Supposing one, he knew in at least 9/10 | Coherent, and “did he know, supposing a release” cannot be asked | Two layers. The answer is 9/10 to 1, with “no release” set aside by name |
| No release, and knowledge at least 1/2 | The same | One layer, and nothing speaks of a release |

The second row is a finding in the alternative, “he did not release it, and had he done so he would have known”. It is no contradiction, and it answers a question the first finding rules out. The method is the consistency algorithm of [Walley, Pelessoni and Vicig](https://sites.units.it/renatop/papers/NETecRep-2.pdf), whose §2.1 gives the first row as its example. Their multipliers are the certificates here.

Requiring weight on every condition could have meant a new search for every question. It does not.

| Statement | Theorem |
|---|---|
| Conditions that can each carry weight can all carry it at once | `live_together` |
| A settled question that allows equality has the same answer with or without the requirement | `Question.settled_live` |
| So does a refuted question that excludes equality | `Question.refuted_live` |

### Three things that surprised me

**Learning more can widen a range.** With release at 3/5 and knowledge at 3/5, release is exactly 3/5. Once the judge learns whether Bo knew, release is 1/3 to 1 if he did and 0 to 1 if he did not. Both ranges contain 3/5 and neither is narrower. This is correct. The shares never said how the two facts relate, and the question now depends on it. Further judgments only narrow a range. A further observation changes the question.

**“Unrelated” needs a number.** Two tables in which release and knowledge are unrelated add up to a table in which they are related. Every judgment here survives adding tables, so “unrelated” alone is not one of them. “Release is 3/5 whether or not he knew” is two of them, and it gives the claim exactly 9/25. The [model tables](../../Law/Weights.lean) of the first check go the other way and multiply. A variable must therefore either depend on each earlier variable or name a source for being unrelated to it.

**The book's own questions are the case of no judgment.** With nothing said, every table of weights is allowed. “Every reading supports” is then a share of 1 under all of them, and “some reading supports” is a share above 0 under one of them. The check compares both with the book's answers on six questions. A weight adds to the language's existing questions and replaces none of them.

## A reading that leaves the result unsettled

The range in the first half came from a tally. The bounds above assumed that every reading settles every result. [The third check](Unsettled.lean) joins the two. A reading that leaves a result unsettled is [divided](../../Law/Weights/Divide.lean) into complete parts, and nothing is assumed about how its weight falls among them. The search then runs as before.

| Question, with the weights of the first table | Share |
|---|---:|
| `available` after Ira's note | 2/3 to 1 |
| The same, given “available in at most one conflict in ten” | 2/3 to 43/60 |
| `deep enough`, given that the gate is `available` | 2/3 to 1 |
| `available` and `unavailable` together | 0 to 1/5 |
| The same, given “never both” | 0 |

The first row is the tally's answer. The second is beyond a tally. It takes a judgment about how the unsettled policy usually comes out, and “at least 3/4” moves from open to No. The judgment covers conflicts after either note, so its whole allowance may fall on this one.

**No rule for an unsettled observation has to be chosen.** In the third row the observation is itself unsettled in two readings. [Fagin and Halpern](https://arxiv.org/abs/1304.1119) compare two rules for this case. Division gives their envelope, which the check confirms from its formula on 30 pairs of results. The other rule intersects with the observation and renormalizes. It counts every unsettled reading as observed and returns 5/7, one number inside the range.

**Division treats two unsettled results as unrelated.** The book knows that `available` and `unavailable` are outcomes of one policy. The parts do not, until a judgment says so.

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

A [judgment](../../Law/Weights/Judgments.lean) is a linear form over the readings that may not be negative. A share, a share within some readings and a comparison of accounts all take that form, because weights are never normalized. Four answers are possible, and each carries its reason.

| Answer | What is shown | Checked by |
|---|---|---|
| Always | Whole multiples of the judgments that add up to the conclusion | `Question.always?` |
| Never | The same for the opposite conclusion | `Question.never?` |
| Open | One allowed table on each side | `Question.open?` |
| Cannot all stand | Whole multiples of the judgments that add up to a loss on every reading | `Question.incoherent?` |

An exact simplex [search](../../Law/Weights/Search.lean) proposes these. Nothing it returns is relied on. The [checker](../../Law/Weights/Certificate.lean) accepts a proposal only by arithmetic, and `Certificate.sound` proves that an accepted certificate holds for every table of weights. A fault in the search could make a question go unanswered. It could not produce a wrong answer. `Question.settled_stays` shows that a settled answer survives any further judgment.

A question asked after an observation counts only the tables that give the observation some weight. “The claim is nine times as likely as release without knowledge” puts knowledge given release at 9/10 to 1, although release itself may have any share from 0 to 1.

A model is a list of named variables. Each has a source, optional parents and a table of weights. `check` refuses a table whose rows have different totals, because that table would shift an earlier share while appearing only to add a report. It also refuses a parent declared later, a missing row and a weight with no stated source. A second scout with no word on the first is refused too. The first version multiplied the two records as unrelated without being told. The theorem covers the combinator. The connection from `check` to its hypothesis is tested here and remains unproved.

**The book decides what can be observed.** An observation in the Passage tests is a ground the book found, such as an admitted and unwithdrawn note N1 behind `affirmation`. Mo is posted at the West gate and Ira is not. The same note about West moves the share to 2/3 when Mo files it and cannot be observed when Ira does. An observation that no reading satisfies is an error. The same holds for a zero denominator. A pending reading blocks the family, as it does for a count.

## Replay

```sh
lake build Law.Weights.Divide Law.Hebrew Law.Quantification
lake env lean --run experiments/confidence/Check.lean
lake env lean --run experiments/confidence/Bounds.lean
lake env lean --run experiments/confidence/Unsettled.lean
```

[The check](Check.lean) compares each updated share in the first table with Bayes' rule computed separately in exact rationals. It verifies that adding Mo leaves the prior at 1/3 under both tables and that Mo's own record is the same in both. It checks all three Release tables for equal element shares. On ten questions about the listed readings of Passage and Release, unit weights give the same answer as `more than half of the listed readings support`.

[The second check](Bounds.lean) asserts every cell of the tables in the second half of this page. It compares the linear forms with the tallies of the first check on 36 questions. It also generates 600 small problems and requires a checked answer for each. All four answers occur. The same statements, each given a condition, must each land in exactly one layer or in the clash. Lists with one layer, with several and with a clash all occur.

[The third check](Unsettled.lean) compares the search on divided readings with the first check's tally on 24 ranges and with the envelope formula on 30 pairs.

## Limits

* **No book syntax.** Models, judgments, observations and thresholds are Lean values in the checks. `lawbook` cannot ask a weighted question, and a book cannot state a weight or a judgment.
* **The numbers are inputs.** Nothing here assesses whether four in five is right or whether two scouts looked independently. Rows three and four differ only in that assumption.
* **Every combination is enumerated.** Three two-valued variables give eight readings, and the search has one unknown per reading. A range over 64 readings took about two seconds here and one over 256 readings about a minute. There is no compact inference, no sampling and no continuous quantity.
* **Judgments are closed and linear.** “At least”, “at most”, “exactly” and “no less likely than” are available. “More than” is a question only. “Unrelated” with no stated share is a product of weights and is outside this form. So is “the note is four times as likely from a deep gate as from a shallow one”, the form in which forensic reports are usually given.
* **The plain question is still there.** `Threshold.problem` uses every judgment on the list and gives the plain check of the table above. `Threshold.ask` and `range` apply the layers.
* **Each unsettled result doubles its reading.** A reading that leaves three results unsettled becomes eight parts. Relations among them have to be stated.
* **A hand-written list needs care.** Generated readings are exclusive and cover the model. For readings an author lists and weights by name, nothing checks either property.
* **Withdrawal is unmodeled.** The book gives a withdrawn note no position. Whether the withdrawal itself is informative would need its own variable.
* **One kind of uncertainty.** Competing interpretations of a rule stay an unweighted list, and an actor's choice stays a choice. This experiment does not nest a share inside either.

[What a weight can decide](../../docs/semantics/weights.md) places these checks in the literature on proof and on imprecise probability, with the objections courts have raised.
* **No legal standard is asserted.** The Release table shows that placement matters. Which placement a particular standard of proof requires is a question about that standard.
