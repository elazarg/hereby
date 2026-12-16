# Trial 20 · A default can point in the opposite direction

[Executable rules](../../examples/ew/costs/costs.ruleset) · [Twelve cases](../../examples/ew/costs/appeals.evidence) · [Official Civil Procedure Rules, Part 44](https://www.justice.gov.uk/courts/procedure-rules/civil/rules/part-44-general-rules-about-costs)

I froze the checker, adapters and order modules at `24db784` before reading the selected text. I chose a rule on costs in England and Wales because it could challenge the distinction between judicial power and its exercise. I found no prior example of CPR 44.2 in this repository. This was a purposive transfer test. The same author interpreted the rule, wrote the cases and checked the results, with no independently sealed answer key.

## What the example says

I modeled direction of payment for an identified costs item between two individuals in a matter already within the rule's scope. CPR 44.2(1)(a) supplies discretion, (2) gives the usual direction if the court decides to make a costs order and allows a different order, and (3) excludes two categories of appeal from that general rule. Paragraphs (9) and (10) restrict a particular direction in a statutory SLAPP claim. The statutory classification and judicial assessment of misconduct are supplied findings.

The model answers three questions independently. Which direction is available under those provisions? Which direction would the general rule favour? Which reimbursement duty follows under the chosen operative-order policy? A general rule is a diagnostic result. It does not supply an order.

Sam lost and Lee won in every case. Each arrow runs from payer to recipient.

| Case | Available | General rule | Ordered duty |
|---|---|---|---|
| No decision yet | Both | — | — |
| Decision to award costs, terms absent | Both | Sam → Lee | — |
| Ordinary order | Both | Sam → Lee | Sam → Lee |
| Different order | Both | Sam → Lee | Lee → Sam |
| Relevant probate appeal | Both | — | Sam → Lee |
| SLAPP with Sam as protected defendant | Lee → Sam | — | — |

All twelve cases passed, including the other appeal exception, an unrelated appeal, misconduct concerning a different item, a qualifying judicial finding, the reverse direction in a SLAPP and a different order in force. The checker compared 36 complete sets of directed tuples. The Hebrew expansion converted back to the original English articles exactly.

## What did and did not transfer

The two modules from [trial 19](../19/RESULTS.md) ran unchanged. The local rules supply different grounds and bind the shared roles to payer, recipient and costs. The existing syntax makes role reuse awkward. For example, `payer is a party  [payer := recipient]` means to test the recipient. Neutral predicate roles or reversible sentence templates would help.

The checker has no built-in priority or default semantics. I explicitly subordinated the baseline to the restriction in paragraph (9) and separated it from actual payment. I treated each modeled award as reimbursement and assumed a matching operative order is needed for the particular route tested. This does not decide the legal effect of irregular orders. The example excludes other routes to costs, amounts, timing, detailed assessment, enforcement and the weighing of discretionary factors. It supplies the decision and current status as facts. It does not check that every supplied fact is consistent with every other one.

```sh
python3 -B trials/20/check.py /tmp/costs
./lawbook run /tmp/costs/costs.book
```

Open `/tmp/costs/costs.html` to inspect the traces offline.
