# Trial 15 · Can two people spend the same units?

**80 of 80 unseen histories matched on the first run.** This covered 1,440 balances and 500 instructions. All histories came from a synthetic generator. The experiment asks whether a Lean implementation agrees with a second, token-based implementation of one fictional policy.

## What changed

Previously the language could decide whether an event occurred and track whether a state survived. Two separate histories could still promise the same units to different people. The new [share library](../../Law/Library/Shares.lean) settles all eligible instructions against one opening allocation for each asset at each instant. The caller defines eligibility and can then refer to individual outcomes and holdings in ordinary clauses.

[The orchard](../../examples/shares.evidence) starts with Ada holding four units and Bo two. Cy has none. Ada offers three to Cy and two to Bo. Cy tries to sell one to Bo in the morning and another in the evening.

| Reading | Morning holdings (Ada, Bo, Cy) | Evening holdings | Why |
|---|---|---|---|
| Both Ada instructions authorized | 4, 2, 0 | 4, 2, 0 | The two claims together exceed four. Cy has nothing to sell. |
| Sale withheld | 1, 2, 3 | 1, 3, 2 | The gift succeeds. Cy can spend the receipt only at the next instant. |

The [local rule](../../examples/shares.ruleset) derives co-ownership from a positive balance below the amount issued. Ada and Bo are co-owners in every reading even though their balances differ. The morning resale fails in both readings. An ineligible instruction is absent from both execution and overdraft results.

## Evidence and reproducibility

1. [9f2a541](https://github.com/elazarg/law/commit/9f2a541) committed the [protocol](PROTOCOL.md), [generator](generate.py) and [digest](sealed.sha256) before implementing settlement. The generator used an OS-random seed. Only four unrelated development draws and the separate orchard example were used before opening the test set.
2. [2f4519a](https://github.com/elazarg/law/commit/2f4519a) froze the interpreter, [Lean client](Run.lean), [scorer](score.py) and [controls](Controls.lean). The scorer translates only openings and instructions into input. It compares sorted lists, including multiplicities, for every closing balance, execution and overdraft. A history needs all three lists to match.
3. [75cd209](https://github.com/elazarg/law/commit/75cd209) published the [draws](heldout.json) and [first result](first.txt). The digest matched. The same author designed both algorithms. This is a holdout of data under a known specification. It is neither a blind legal interpretation test nor evidence that a real priority dispute should be decided this way.

From the root, use the pinned toolchain with the checkout at the freeze or the current version. At the freeze, supply the published JSON from the next commit.

```sh
lake build Law.Hebrew
lake env lean --run trials/15/Controls.lean
lake env python3 -B trials/15/score.py lean
python3 -B trials/15/sensitivity.py
```

The last command is a post-run comparison added after the freeze. It measures whether the sample can distinguish nearby policies. The independent baseline agreed on all 80 cases.

| Change to the comparator | Histories that changed |
|---|---:|
| Accept all instructions regardless of authorization | 58 |
| Require a strictly positive remainder | 46 |
| Accept individual requests that fit, in input order | 22 |
| Let later sender groups spend receipts from earlier groups at the same time | 7 |
| Settle sequentially in input order with immediate receipts | 28 |

The small count for early spending is a reason to retain the explicit same-instant example. The controls also give two clock labels the same timestamp, check consensus and all four printed forms, and reject ten malformed documents including attempts to supply computed outcomes.

## What is proved

`Law.Book.Library.Shares.conserved` proves that the sum of holdings after one batch equals the opening sum for any list of movements with both parties present and distinct holder keys. The proof bounds paid debits by each opening balance and sums the same paid amounts by sender and by recipient. It uses no bound on the number of units. The evaluator also checks each opening total and each computed total against the declared issue.

Conservation alone would permit moving units to the wrong recipient or rejecting every request. The held-out checks target those mistakes. The theorem covers the batch function, leaving parsing, chronology, eligibility and the intended meaning of the rules outside its scope.

## Boundaries

The input is a complete finite ledger, with exactly one instruction tuple per ID. Each asset has a fixed positive supply. Omitted opening positions are zero. Positive transfers must have different parties. The amount domain must include the resulting balances, including zero where relevant. Use a common integer subdivision for fractional shares. Clocks with equal numerical times settle together regardless of file order.

The policy rejects an overcommitted sender's whole batch for that asset. This prevents ordering by accident. It does not determine legal priority. The model has no issuance during the history, cancellation, contingent title or retrospective correction. One native calculation is supported per document. A useful next test would change priority while keeping the eligibility rules and evidence fixed.
