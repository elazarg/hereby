# What changes when a tie can win?

The council can pass a tied motion. The trust can authorize two competing plans for a register with one slot.

One variation keeps the tie rule and excludes split votes. Two others require a strict majority for approval. The first broadens the notice to include ties. The second keeps that notice and allows the registrar to refer a case for review.

## Decisions and direct grounds

| Before | After | Question | Shared settings | Lost | Gained | Changed tuples | Changed grounds |
| --- | --- | --- | --- | --- | --- | --- | --- |
| [Council](council.parts) | [Council with ties](council-half.parts) | `vote.passed` | 1 | 0 | 0 | 1 | 3 |
| [Trust](pair.parts) | [Trust with ties](pair-half.parts) | `vote.passed` | 27 | 0 | 0 | 2 | 4 |
| [Trust](pair.parts) | [Trust with ties](pair-half.parts) | `disposition` | 27 | 0 | 0 | 3 | 3 |
| [Trust with ties](pair-half.parts) | [Ties, excluding splits](no-split.parts) | `disposition` | 21 | 6 | 0 | 0 | 0 |
| [Trust](pair.parts) | [Broader notice](notice.parts) | `disposition` | 27 | 0 | 0 | 0 | 0 |
| [Broader notice](notice.parts) | [Referral allowed](referral.parts) | `disposition` | 27 | 0 | 0 | 0 | 0 |

Each row counts settings of the findings used in that comparison. Both council records project to one setting because Bo’s objection affects none of these outcomes or direct grounds. Changes count tuples and ground applications that differ somewhere on the overlap.

| Council motion | Before | After | Direct grounds dropped | Direct grounds added |
| --- | --- | --- | --- | --- |
| `vote.passed(park)` | No | No | — | — |
| `vote.passed(school)` | No | Yes | — | `vote.At least half` |
| `vote.passed(empty)` | No | No | — | — |
| `vote.passed(bridge)` | Yes | Yes | `vote.Strict majority` | `vote.At least half` |

All 9 checks of attached library contracts pass across the 7 assemblies. The [trust’s own safeguard](exclusive.contract) asks whether at most one plan is authorized. It fails in the example below.

## One split vote, three treatments

`signs(Ada, West)`, `signs(Bo, East)`. In every example, unlisted signatures are false.

| Arrangement | Admitted | Approved | Permitted entry | Safeguard on all admitted records |
| --- | --- | --- | --- | --- |
| [Trust](pair.parts) | Yes | None | Close | Yes |
| [Trust with ties](pair-half.parts) | Yes | East, West | None | No |
| [Ties, excluding splits](no-split.parts) | No | — | — | Yes |

A complete list cannot help when no entry is permitted. The [restriction](no-split.law) excludes exactly the 6 blocked records. The safeguard then passes. The 21 remaining records keep the same entries and direct grounds.

## What can the registrar do with the list alone?

A safe choice works for every record producing the same list. Recovering all options requires the entire set of permitted actions to agree. An empty set can be known exactly.

| Arrangement | Official sees | Chooses from | Records | Lists | No action | Safe choice | All options known |
| --- | --- | --- | --- | --- | --- | --- | --- |
| [Trust](pair.parts) | `vote.passed` | `disposition` | 27 | 3 | 0 | Yes | Yes |
| [Trust with ties](pair-half.parts) | `vote.passed` | `disposition` | 27 | 4 | 6 | No | Yes |
| [Ties, excluding splits](no-split.parts) | `vote.passed` | `disposition` | 21 | 3 | 0 | Yes | Yes |
| [Broader notice](notice.parts) | `notice.passed` | `disposition` | 27 | 4 | 0 | No | No |
| [Referral allowed](referral.parts) | `notice.passed` | `response` | 27 | 4 | 0 | Yes | No |

The [broader notice](notice.parts) lists tied plans as well as approved ones. It changes no approvals or entries. The two records below give the same notice but require different entries. The [referral power](referral.law) adds a common response and makes no entry.

| True signatures | Notice | Permitted entry | Permitted responses |
| --- | --- | --- | --- |
| `signs(Ada, East)` | East | Close | Close, Refer |
| `signs(Ada, East)`, `signs(Bo, East)` | East | File East | File East, Refer |

The registrar can close on an empty notice and refer on any other notice. When both plans appear, either response is safe.

| Notice | Records | Safe responses |
| --- | --- | --- |
| None | 3 | Close |
| East | 9 | Refer |
| West | 9 | Refer |
| East, West | 6 | Close, Refer |

## Checking this report

[Reproduce or replay the evidence](impact/README.md). The independent reader checks the saved programs, comparisons, settings, examples and choices. Repeating the contract checks and the original planning and preservation commands requires Law. These results cover only the linked assemblies and the stated questions.
