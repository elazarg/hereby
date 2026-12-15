# Trial 19 · Portable rules and binding orders

[Association panel](../../examples/panel.book) · [Rescue rules](../../examples/il/rescue/rescue.ruleset) · [Nine order cases](../../examples/il/rescue/orders.evidence) · [Shared definitions](../../Law/Library/Orders.lean)

This is development material. Both examples informed the design. The association is fictional. The Hebrew example adds a reading of §2(b) of the [1998 enactment](https://fs.knesset.gov.il/14/law/14_lsr_211515.PDF) to trial 18. The original §1 experiment is in commit `5b9b502`.

A power can exist without an order. A purported order can exist without a finding that it is in force. The exercise module checks the power and the matching order, then requires that very order to be operative. A second module assigns reimbursement as the consequence. Clients choose whether to import this policy. Different rules may give effect to defective orders or authorize different remedies.

| Same experiment in both clients | Power | Duty to reimburse |
|---|---|---|
| Qualifying circumstances alone | Yes | — |
| Order A issued, only B operative | Yes | — |
| Matching operative order | Yes | Yes |

A dash means no derivation. Each item identifies one claim component in one proceeding. The issuing institution is fixed by the example. Separate proceedings, panels or units of relief need distinct item identities or a wider contract. We do not compute damages, review an order’s validity, or infer enforceability in general.

In the association, notice and panel jurisdiction supply the power. The Hebrew client checks that the obligor caused the qualifying danger, the rescuer fulfilled the duty, and the same assistance involved a reasonable expense. The rescued person can be the cause. I count statutory assistance for this purpose. I leave reasonableness and the order's current force to evidence. I model expense items only and do not cover §2(a), amounts, sanctions or competing laws.

## Checks

```sh
lake build Law.Hebrew
lake env lean --run trials/19/Portable.lean
python3 -B trials/19/check.py /tmp/orders
```

Open `/tmp/orders/orders.html`. Both books survive expansion into the other language and recovery. The panel tests cover 32 evidence subsets and seven substitutions. Nine rescue cases vary the order, item, person, causal link, duty, assistance and expense. Removing one service from a statutory list preserves its identity. Two premises holders yield two duties and delivery to only one satisfies only that one. Trial 16 now tests judgments about the wrong occurrence of misconduct.

The portable test imports only `Law.BookRun`. It checks a client-supplied catalog, reversed imports, fulfillment as a provider, missing and ambiguous modules, a cycle and forged derived evidence. The core proof is relative to a fixed catalog. Rebuilding a catalog with different definitions can change an old book's meaning.
