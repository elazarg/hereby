# Trial 11 · Who gets the stall?

Ria checked in late and paid one crown. The records disagree on whether she held a pass. The clerk served a notice naming two grounds for transferring her reservation to Tev.

| Reading | Delay | Shortfall | Is the notice supported? |
|---|---|---|---|
| No pass | Yes | No. The fee is one crown. | Yes |
| Pass | No. The pass excuses delay. | Yes. The fee is two crowns. | Yes |

**Tev gets the stall. Ria gets all three crowns back.** The notice works on both readings. The market may keep money only for a particular allegation made out on both. Neither qualifies.

This is [card 3](CHECKLIST.md) of an independently written fictional provision. [Run the example](GUIDE.md) or inspect the [complete document](market.framework). The market’s rule on evidence was supplied by the author. It has no claimed authority outside the experiment.

## Where the first draft stopped

We [froze](PROTOCOL.md) the language and scoring rule, then opened the provision. We recorded an [interpretation](READING.md), translation and output before opening the separate [answer key](KEY.md). Two further passes on different targets were scored separately. The exercises use different agents on the same platform and locally checked hashes. They have no external timestamp or human legal review.

| Check | First draft | Revised document |
|---|---|---|
| Grounds on each reading | 16/16 | 16/16 |
| Legal change and holder | 9/9 each | 9/9 each |
| No service distinguished from failed service by the output | No | Yes |
| Per-ground amounts | 18/18 with two extra passes | 18/18 in one run |
| Refund | No output | 9/9 |

[First score](FIRST_SCORE.md) · [Revised comparisons](revision.txt) · [First draft](first.rules) · [Revised rules](market.rules)

The transfer decision from trial 10 generalized. The obstacle was that its label ended the computation. An operator could run the system again for each allegation, then subtract the deductions by hand. To express the whole rule the next clause needed a usable finding.

## What crossed the boundary

The first stage produces two different relations. One carries the reservation and the ground. One deliberately drops the ground.

```text
Under "8.4 At least one"
  require "named and incurred" for "reservation", "ground"
  conclude "covered" for "reservation"
```

The second stage receives the tuples that survive each stated test.

```text
Keep "covered" in every reading as "transfer"
Keep "named and incurred" in every reading as "established allegation"
```

For the first line we ask whether every reading has some ground for this reservation. For the second we ask, separately for each ground, whether every reading supports that same ground. Further ordinary clauses assign the stall and authorize particular deductions. A small [balance library](../../Law/Balance.lean) charges each specified tuple once. Its conservation proof concerns the three-crown fund. It leaves the identity of the depositor and the payment time to the fictional provision. The check-in payment never enters the fund.

The first version treated money as dates and needed a fictitious register at one instant. The revision compares natural numbers in the same domain and takes a list of complete accounts. The amended rules are longer, 101 lines against 80 for the two original rule sections. The complete card 3 document is 125 lines against 126 because it needs less scaffolding. These are large documents for a short provision. No human readability result follows from round-trip proofs.

## Two tests for losing information

**1. Swap the payments.** In both cases both readings say Ria was late, one grants a pass, the payments are zero and two, and each ground holds once. The clerk named both.

| File | No pass | Pass | Holder | Refund |
|---|---|---|---|---|
| A | Pays 2, Delay | Pays 0, Shortfall | Tev | 3 |
| B | Pays 0, both | Pays 2, neither | Ria | 3 |

The individual frequencies match. Keeping separate frequencies loses the pairing between the pass and the payment. Our 12-reading domain gives 66 distinct two-reading files. Comparing those files turned up four pairs with matching frequencies and opposite transfers. The [search](compare.py) groups the two-reading files by the multisets of time, pass, payment, fee and each ground’s truth values. There was no collision among singletons. Form combinations within an account before summarizing over accounts.

**2. Change the counting rule.** A second agent saw the market provision and its case cards. We [froze the revision](TRANSFER.md) before opening the [additional challenge](BONUS.md). Three new cards under the same rule passed. The two remaining cards replace unanimity for deductions with a strict majority of the listed readings. The original program failed on card 13. Its agreement on 14 was coincidental. See [the failure before the next change](TRANSFER_SCORE.md).

| Card | Named grounds in order | Count for S | Required refund | Before counting |
|---|---|---:|---:|---:|
| 13 | D, S, S | 2/3 | 1 | 3 |
| 14 | D, S, S, D | 2/4 | 3 | 3 |

The two files have exactly the same distinct local result tables. [Lean proves](../../Law/Replication.lean) that any collection of every-reading and at-least-one-reading links gives the same set of summaries for files matching this way. Fix the final rules, public domains, dates and fund and they must also give the same decision. This covers even links the translator omitted. The theorem concerns the fixed local output vocabulary. A different local program could expose more information.

One new scope on [one line](majority.framework) made both cases pass. This is a repair on known examples.

```text
Keep "named and incurred" in more than half of the listed readings as "established allegation"
```

Every named reading contributes at most one vote for each tuple. Repeating a proof inside one reading has no effect. Repeating card 13’s first reading under another name creates a tie and raises the refund from one to three. The [proofs](../../Law/Across.lean), [checks of all 45 support counts through eight rows](counting.txt) and [extra cases](majority.txt) separate those operations. I would use this clause only where a source defines which entries to count. A software representation can split one physical possibility into several records. Counting those records by default would let a modeling choice change the legal result.

## What review caught

- In the old watch exercise, removing one identity check preserved every named result set on 15 readings and all nine dispositions. It inflated the matches supporting K from 6 to 21. The new mark can be either K’s flare or an unrelated flash. The broken clause credited the absent flare and changed Hold to Pay. [Reproduction](Occurrence.lean) · [Output](occurrence.txt)
- An early market draft accepted two amounts for one payment. This reduced the card 3 refund from three to one. [Exactly-one requirements](../../Law/Columns.lean) now check even empty groups.
- An independent reader moved the notice entries into one reading. This made the rule report no service for an uncertain notice. For this provision the actual notice is fixed. The revised document permits only lateness, pass and payment to vary. The reviewer also changed dates without changing the summaries. The public frame must remain an explicit input to the second stage.
- On the old watches a roster-wide negative guard refused a stipend to V, a person outside the requested decision. [The reusable decision rules](roll.rules) now bind the negative branch to K. The [tests](Control.lean) compare full output sets for all nine watches and retain a coverage gap as unresolved.

The verifier rejects 18 malformed or inconsistent market inputs and edits. A well-formed but wrong change from “every” to “at least one” still passes checking and changes the refund on card 3 from three to zero. This is why the [contrasts](control.txt) matter.

## What I would keep

Keep ordinary typed results, a declared order of evaluation, explicitly correlated readings and an explicit statement of what must agree. Put fixed deductions in a small library. Keep counting a separate choice. The market’s authority to transfer, the clerk’s actual service and the later financial consequence still deserve separate treatment in a future test of attempted, invalid and corrected acts.

The examples cover finite nonrecursive rules and a fixed schedule. They do not establish a general theory of conflicting authority, a probability model, or a way to infer the correct set of readings. The next useful challenge is to hold the evidence fixed while changing the rule that decides which readings a decision-maker may consider.
