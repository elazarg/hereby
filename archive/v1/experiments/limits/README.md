# What can a rule forget?

These are design probes for the [proposed language changes](../../docs/NEXT.md). The first three use the live Lean evaluator. The fourth is a separate finite reference model. The table below keeps the original baseline alongside the [live implementation](../identity/README.md).

```sh
bash experiments/limits/check.sh
bash experiments/limits/build.sh /tmp/limits.html
```

Open the generated reader and append the fragments below. **Rule text** shows the checked definition. **Compare evidence across readings** shows the changed inputs.

## One crate, two promises

[Orders](orders.book) imports the existing promise library. Kim gives two prospective assurances, both to Jo for a crate on Wednesday. Each is an undertaking. The old question is whether there was a matching delivery. The new question is which purchase order that delivery satisfied.

| Reading | Claim IDs | Discharged | Why |
|---|---|---|---|
| Same order repeated | A | A | Both statements concern A |
| Second independent order | A, B | A | R is credited to A |
| Second receipt | A, B | A, B | S is credited to B |
| One receipt counted twice | A, B | Neither | R is disputed and this policy rejects both allocations |
| Wrong recipient on second receipt | A, B | A | S records delivery to Kim |

Use `#1/2/88/0` and switch between readings 2 and 3. For the collision, inspect `#1/4/85/0`. In all five readings the original queries at `#1/2/42/0` and `#1/2/54/0` have identical grounds. Two grounds support one action tuple. A matching delivery establishes the library's single performance. Counting the grounds would also count a reminder twice.

This fixture assumes one statement per day, one crate per order, complete receipt evidence and no shared performance. Its use of the day as a statement key is deliberate shorthand for this tiny test. Two same-day statements require separate occurrence IDs. A real allocation policy must also state who can assign receipts, which allocations count and whether one delivery may satisfy several duties. The test demonstrates an encoding and a distinction, without settling those policies.

## Where the evaluator stops

[Check.lean](Check.lean) retains the first reading and adds unused values to the orders domain. The only relevant order remains A. `double allocation` binds a receipt and two order roles. Its input has two possible receipt identifiers and only one actual credit.

| Orders in domain | Candidate assignments for this clause | Observed on a6fdb2f |
|---:|---:|---|
| 181 | 65,522 | Same trace |
| 182 | 66,248 | Rejected by the 65,536 assignment limit |

The exhaustive reference reaches the limit before testing inequality. The live evaluator now returns the same trace in both cases. Joining the single credit with itself produces **one** candidate before the inequality test. The check compares all grounds at 181, verifies the reference limit at 182, and inspects the first and last pages of both assignment spaces. The counts refer to this one clause. They do not measure elapsed time.

## What a permission filter erases

The existing [office](../filing/office.book) generates the subsets of Cy and Di. Jo must file for Di and is prohibited from filing for Cy. The registry gives each actual filing effect. Filtering out any choice containing a forbidden act would delete two of four readings, including the mixed case. Filtering individual recipients instead would make that case indistinguishable from the compliant filing for Di alone.

In `#2/4/9/0`, inspect the registration for Cy. Keep the same reading and ask about the [prohibition](../filing/office.book) at `#2/4/7/0`. This is a fictional institution. It demonstrates a distinction among admission, permission and effect.

## When two histories may share a state

[history.py](history.py) enumerates walks on the square A–B–C–D–A starting at A. Players alternate, so the current square determines whose turn it is. A third or fourth visit allows a draw claim, while the fifth ends play automatically. A claim is an optional terminal branch. The game isolates a history question and omits chess move rules, advance claims, other endings and strategic incentives.

The reference uses the whole path. A separate implementation receives the current square and a vector of four visit counts. It computes the next positions arithmetically. The check compares every menu, child state and terminal cause. It also interns complete future trees bottom-up using square, labeled choices and child tree IDs. Two histories may share a key for this test only if they have identical future trees.

| Candidate key | Keys reached | Keys merging different futures |
|---|---:|---:|
| Square | 4 | 4 |
| Square and its visit count | 20 | 15 |
| Square and counts for all squares | 281 | 0 |

There are 24,091 movement prefixes including the initial state and automatic ends, 11,268 opportunities to claim and 12,046 automatic ends. There are 240 distinct future trees under the chosen observations. The 281-key representation is sufficient and leaves some redundancy. A key that preserves play can still lose which path was actually taken.

An example to try by hand is **ABABA** versus **ADADA**. Both are on A for the third time. Both can claim or move to B or D. After B, the first can claim immediately and the second cannot.
