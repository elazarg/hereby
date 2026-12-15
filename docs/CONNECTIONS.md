# What has to survive a legal decision?

*Reading V, LAS, Vegas and VegasCore alongside the [legal frameworks survey](FRAMEWORKS.md) · 14 December 2026*

The first survey asked whether two readings of a provision give the same answer. V led me to a different test. **If two offices agree on every answer today and hand the file to a third office, can that office handle tomorrow's correction?**

I found an example where the answer is no, proved which information suffices, then broke that proof's assumptions by giving the reviewer one more operation. This is my reading of the connection between the projects. None of the four needs to be a dependency of a project about law.

## What I would borrow from V

### Keep the result together with its consequences

In V's register example (`../v/examples/receipt.v`), the call to `settle` costs three steps when it returns zero and five otherwise. The next branch costs three steps on zero and one otherwise. The two feasible totals are 3 + 3 and 5 + 1. Budgeting for 5 + 3 combines incompatible cases. I ran the checker and got exactly six.

V's receipt (`../v/V/Receipt.lean`) expresses the debit in terms of the returned register. Applied to the [pension comparison](FRAMEWORKS.md#7-which-disputes-actually-change-the-answer), the corresponding discipline is to carry one interpretation through both sides of the comparison. Mixing the most generous reading of one proposal with the least generous reading of the other can reverse the ranking.

### Ask what another author can prove from the interface

The sharper example is the ticket test (`../v/tests/measures.py`). A provider reserves the requested width. A second provider secretly requests zero. With only the tested resource budgets, the preparation summaries agree. After another allocation, one retry produces `[9, 8]` and the other leaves `[9]`. I reran the regression, including the negative tests.

V's repair (`../v/examples/library/booking.vlib`) is unusually precise. A successful order establishes a lower bound on the private ticket's width. Releasing the ticket gives back at least that much spare capacity. The wrapper (`../v/examples/library/prepare.vlib`) can now promise enough room for a retry. Dropping either promise defeats the proof. The caller never needs the private constructor.

There are three distinct statements here.

1. Conformance (`../v/V/LinearContract.lean`) covers the receipts a provider returns and, when promised, its ability to return one at the stated allowance. A funded refusal can satisfy progress.
2. Replacement (`../v/V/LinearComposition.lean`) can preserve the public resource guarantees even when the providers return different exits or data.
3. Reservation at any available space (`../v/V/OwnerObservations.lean`) has a sharper, necessary and sufficient condition. The unchanged buffer already has enough spare capacity.

For an administrative procedure, a timely response, an award in the correct amount and a record sufficient for review are three separate promises. A rejection with reasons might meet the first and third. A correct payment might meet only the second.

## A small experiment with the pension model

I kept the code from [Appendix A](FRAMEWORKS.md#appendix-a-comparing-the-pension-proposals). It uses the [Israeli project's calculation](https://github.com/matanpaul/lean-israel-law/blob/cb7112ee6cb369fef24ffc7ab5467bc3281cd791/IlLaw/PensionImpact.lean#L15-L41) and allows the seniority increment on spouse and child supplements to vary independently. I introduced one operation. The reviewer may add eligible children omitted from the file. Everything else stays fixed, including the policy, wage, credited years and deferral.

### A total can be right and still leave the reviewer stuck

Use bill 381, the higher wage setting, no spouse, an applicant under 80 and initially no recorded children. These are synthetic records. The model assumes eligibility.

| Monthly amounts in shekels | File A | File B |
|---|---:|---:|
| Credited years | 22 | 25 |
| Deferral years | 5 | 4 |
| Original amount under every reading | 6,195.60 | 6,195.60 |
| Add one child, without seniority on that supplement | 7,847.60 | 7,847.60 |
| Add one child, with seniority on that supplement | 8,574.48 | 8,673.60 |

The personal amount has the same multiplier in both files. `1.44 × 1.25 = 1.50 × 1.20`. Deferral does not apply to the child supplement in this calculation. Its two possible seniority multipliers differ by 0.06, worth **₪99.12** on the rounded ₪1,652 component. The original totals agree exactly, even before final display rounding.

[`cannotCorrect`](../experiments/Review.lean) proves there is no function from the four original answers to the corrected amount that works for all model inputs. A different algorithm cannot recover information absent from its input.

### A record that works for every addition

For a fixed policy, retain five quantities.

| Field | What it buys the reviewer |
|---|---|
| Amount before applying seniority to dependants | A starting amount, including the personal increase and ordinary supplements |
| Spouse seniority increment | Apply or omit that increment |
| Child seniority increment in total | Apply or omit that increment independently |
| Number of child positions left before the cap of two | Work out how many additions will count |
| Seniority increment for the next child, zero at the cap | Price newly counted children |

[`add_correct` and `review`](../experiments/Review.lean) prove that updating this record agrees with recomputing from the original facts, including the new record for further corrections. The reviewer receives no individual deferral or service history from the algorithm as a separate field.

There is a converse. For a positive rounded per-child component, two records agree **if and only if** the answers agree under every reading after every possible number of additions. Testing zero, one and two additions suffices. With zero additions the reviewer can recover the first three quantities. Two additions expose the remaining room, and one exposes the extra seniority increment if any room remains.

This is minimal in terms of distinctions. Every sufficient summary must separate any two files this record separates. It says nothing about the fewest fields or bytes. The fields can also reveal underlying facts by inference. Whether anyone is entitled to see them is a separate question.

### Give the reviewer one more operation

Allow removal of a child entered by mistake. Two children and three previously had exactly the same record. Removing one from each leaves one and two counted children. For file B with those starting counts, the new amounts with seniority are ₪8,673.60 and ₪11,151.60.

The revised record keeps the uncapped count and the earlier calculation evaluated at zero children. A correction updates the count, then uses the proved addition operation. [`revise_correct`, `revised_read` and `exact_revisionRecord`](../experiments/Review.lean) establish the update, readout and converse for removals and additions. Removal beyond the count saturates at zero in this arithmetic model. The edit represents a correction to a fixed file, with no passage of time. Whether an edit is authorized or substantiated remains outside the calculation.

## What the other projects add

**LAS asks who can use information.** I replayed trial 02 (`../las/trials/02/withdrawal.py`). Declining to commit and later withholding an opening both produced a missing value. With a revised refund rule four of the nine original result pairs require incompatible payouts. Distinguishing the public events fixes all 16 revised pairs. The private choice can stay hidden.

Trial 05 (`../las/trials/05/README.md`) gives a second test. Delegating a decision (`../las/las/rights.py`) moves control while information and proceeds follow separate rules. A one-bit recommendation originally preserves the best value for the principal. I reproduced the loss of `105/101` when the rejection payment changes from 100 to 120. Offers of 110 and 130 had produced the same bit. The new threshold puts them on opposite sides. An amendment can invalidate an existing delegation arrangement even when the decision maker and permitted responses stay fixed.

**Vegas asks when a condition can be checked.** In Monty Hall (`../vegas/examples/MontyHall.vg`), the host's announced door can be compared with the guest's choice immediately. The comparison with the hidden car is deferred until reveal. The emitter tests (`../vegas/src/test/kotlin/vegas/backend/vegascore/SourceProgramTest.kt`) separately check selected payouts in Lean. For a filing procedure, distinguish when a statement was made, when someone could verify it, and what follows if it was false.

**VegasCore asks exactly what survives implementation.** Its implementation problem (`../VegasCore/GameTheoryExtensions/Analysis/Implementation.lean`) specifies an observable distribution, an equilibrium condition and a fidelity requirement. In a rejected opening (`../VegasCore/VegasTests/GuardRejectedTraffic.lean`), two private bits yield the same abstract failure. The included message still reveals the bit. I also replayed the LAS scheduling comparison (`../las/trials/11/diagnostic.py`). The same 289 action paths and scores leave the second player with 165 distinguishable decision situations under ordered opening and 93 under joint opening. This follow-up checks scores, without validating balances. Agreement on final payments leaves procedural questions open.

## Where the analogy needs care

A programming language can make an illegal action impossible. A legal model often needs to retain the attempt, decide whether it took effect, and determine what duties or remedies arose. For example, imagine an officer orders payment without a required consultation. The order might still bind the office. A model that rejects the event at entry cannot express that combination. Likewise, assigning one person's power to act need not move the principal's claim or erase the agent's duties. V's single-use ownership is a good fit for a once-only exercise of a power. It would be a substantial extra assumption for a general theory of rights.

Two useful precedents connect the strands. [Nash, Segoufin and Vianu on database views](https://dbucsd.github.io/paperpdfs/2010_3.pdf) separate whether a view determines an answer from whether a query in a chosen language can compute it. The experiment supplies both a test and an explicit update. [InstAL's institutional modeling guide](https://instsuite.github.io/guide/) models events, powers, permissions and duties with deadlines and violations. These offer a way to ask which changes of legal position an event can cause. [Jones and Sergot](https://www.doc.ic.ac.uk/~mjs/publications/InstitPower.pdf) explain the distinction between power and permission.

My candidate for the next test would be a **delegated correction**. Fix the record and the reviewer's task before choosing a new client, as in V's library trials (`../v/docs/Evaluation.md`). Compare a claimant correcting the file with a representative submitting the same evidence. Specify who can submit, who may see each fact, who receives payment, and what survives a refusal or withdrawal of authority. Look for two histories that return the same amount but require different next actions. An example that forces a change to the proposed interface is a useful result.

## Evidence and reproduction

I read local snapshots of V (`a95b0e4`), Vegas (`fc688a6`), VegasCore (`87f6e1d5`) and LAS. Paths beginning with `../` refer to sibling projects relative to the root of the law repository. I ran the existing V executable on `examples/receipt.v` and `examples/library/prepare.vlib`, ran `python3 -B tests/measures.py`, and replayed LAS trials `02.withdrawal`, `05.adviser`, `11.diagnostic` and `11.timing`. I inspected the Vegas and VegasCore source and proofs without rebuilding those projects.

To reproduce the pension experiment, follow the [Appendix A setup](FRAMEWORKS.md#appendix-a-comparing-the-pension-proposals) at the linked revision with Lean 4.36.0. Save the Appendix A block as `PensionProbe.lean` and [the new proof](../experiments/Review.lean) as `Review.lean` beside the imported `IlLaw` directory. After building the three `IlLaw` dependencies, run the following in that directory.

```sh
export LEAN_PATH=.
lean +leanprover/lean4:v4.36.0 -o PensionProbe.olean PensionProbe.lean
lean +leanprover/lean4:v4.36.0 Review.lean
```

I checked the new theorems' axiom dependencies. They use at most propositional extensionality, classical choice and quotient soundness. Nothing here establishes that the synthetic households qualify in practice or that the encoded interpretations are legally correct.
