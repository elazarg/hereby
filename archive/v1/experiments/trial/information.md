# Knowing enough to act

Open [desk.html](desk.html) locally to try this extension of the [waiver trial](README.md). The web page computes the example using sets. [information.py](information.py) checks that calculation against all three implementations.

Assume two independent, reasonable notices, one for A and one for B, with no reliance objection. At least one reached the seller. The buyer can reliably deliver one more notice for a single term. The goal is to restore strict performance of both. This limit is a resource assumption in the experiment.

| Receipt check | Possible prior receipts | Safe response |
|---|---|---|
| A arrived | A alone, or both | Send B |
| A did not arrive | B alone | Send A |
| No reply | A alone, B alone, or both | None within the budget |

A truthful answer suffices even though a yes leaves open whether B arrived. The buyer need never establish the complete legal position. If silence is possible the guarantee disappears. If the buyer can send a combined notice the guarantee returns even without checking.

Now change the evidence to “either both arrived or neither arrived”. Each individual receipt is still uncertain. Even perfect information fails to guarantee success because one possible world needs both actions. Any representation keeping only a separate unknown bit per term loses this distinction.

## When are two procedures equivalent for action?

Fix an objective. Each reachable reply gives one row containing the actions that meet the objective in **every** compatible world. An available menu must intersect every row. We assume a common menu, a single choice after the reply, no probability threshold and no preference among successful choices.

[Menus.lean](Menus.lean) proves that every menu winning under procedure P also wins under Q exactly when each Q row contains some P row. In one direction, reuse the choice from that P row. In the other, take a Q row lacking such a counterpart and offer every action outside it. That menu works for P and fails for Q. The proof allows arbitrary action sets and uses classical choice to form policies.

For finite tables this gives a compact summary. Drop duplicate rows and every row strictly containing another. The remaining rows characterize the winning menus. Do keep the original reply labels to execute a policy. Two procedures can exchange the meanings of yes and no while retaining the same winning menus.

We enumerated all 15 nonempty subsets of the four receipt patterns and every partition of each subset into observable replies. The resulting 51 information structures give only five distinct guarantee profiles over the 16 menus. Direct policy enumeration agreed with row reduction and the theorem's criterion in all 2,601 ordered comparisons. Possible silence gives overlapping reply classes, tested separately.

For this example the five profiles have a short description. A menu must offer one of the following capabilities, depending on the evidence and procedure.

1. Any action at all, including doing nothing.
2. An action covering A.
3. An action covering B.
4. An action covering A and an action covering B, potentially different actions selected after different replies.
5. One action covering both.

The fourth and fifth distinguish learning enough to adapt from having to commit in advance.

## Consequence for Law

[Procedure](../../Law/Procedure.lean) already supports learning a specified answer and reaching a permitted exit. This experiment asks a third question. Can the reviewer choose an intervention whose legal consequences meet a goal across the remaining records? We compute those consequences by replaying the same action against each record. The example gives a reason to investigate a derived goal in the planner. It supplies no reason yet to add a language primitive.

The next stress test is a case where further information gathering consumes the resource needed to act. The one-step theorem assumes the observation has already been made. Counting actions after a free observation could overstate access when procedure itself has a cost.

## Replay

After building Law.Hebrew, run from the repository root with assertions enabled.

```sh
lake env lean experiments/trial/Menus.lean
python3 experiments/trial/information.py
```
