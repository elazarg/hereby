# Language experiments

The [trial notebook](../docs/TRIALS.md) indexes the numbered studies. This directory contains follow-up questions and smaller comparisons. Run commands from the project root.

## Included in the live checks

Run `bash experiments/check.sh` for this group alone.

| Question | Start here |
|---|---|
| Can an indexed evaluator preserve every ground and every evidence requirement? | [Courier routes, recursive graphs and witness analysis](engine/README.md) |
| Which premises actually change a decision? | [Withdrawals, joint changes and focused queries](impact/README.md) |
| Can a rule consume a partial decision or a computed balance? | [Flight and ledger](calculations/README.md) |
| What follows when only some candidates have been checked? | [Roster bounds and quantification across readings](quantification/README.md) |
| What if a report contradicts a measurement? | [Source attribution, withdrawal and competing policies](reports/README.md) |
| How likely is an outcome, and how much does a second report add? | [Weighted readings, observations and shares](confidence/README.md) |
| Can the rule compute a majority, a ratio or a player's remaining reserve? | [Exact quantities and grouped totals](quantities/README.md) |
| Can one engine handle illegal moves and prohibited filings? | [Steps and event replay](steps/README.md) |
| Can one book describe an entire game? | [Lantern Paths and the turn runner](turns/README.md) |
| Which order did one act settle? | [Identity, allocation, roster evidence and indexed evaluation](identity/README.md) |
| What does a promise commit the speaker to? | [Delivery and availability](promises/README.md) |
| When does the evidence establish “not yet”? | [Written undertakings, delivery, authority and repeated notices](evidence/README.md) |
| How can two tests share an inference policy and keep separate evidence? | [Named imports and the rule inspector](instances/README.md) |
| Which distinctions survive when legal terms become rules? | [Quantities, status and delivery](structure/README.md) and the [register and coverage regressions](composition/README.md) |
| When is a missing result outside the rule’s scope? | [Applicability, counts and queries](applicability/README.md) |
| How do recursive rules find a path without a fixed depth? | [Induction](induction/README.md), including commands for the separate trial 23 corpus and larger sweeps |
| Which grounds survive withdrawal of a source? | [Positive support](../Law/README.md#positive-books-and-provenance), [comparison](uniformity/Compare.lean) and [boundary cases](uniformity/Boundaries.lean) |
| Can a filer choose a plan using only what they know? | [Filing](filing/README.md) |
| What can two actors guarantee together? | [Handoff](handoff/README.md) |

## Separate studies

| Study | How to run it |
|---|---|
| [What does the rule know?](depth/README.md) | `python3 -B experiments/depth/run.py --html /tmp/depth.html` checks 73 books, edits facts and conditions, and compares 19 variants over 4,741 scenarios |
| [Language limits](limits/README.md) | `bash experiments/limits/check.sh` tests identity, the cost of binding roles, admission policies and history summaries |
| [Games and fiction](play/README.md) | `python3 -B experiments/play/build.py /tmp/play.html` verifies 70 readings and generates the interactive tour |
| [Clause composition and dependency checks](composition/README.md) | `bash experiments/composition/check.sh` runs the 89-book survey, dependency regressions and awareness example |
| [Interpretations and amendments](../docs/semantics/README.md) | `bash experiments/semantics/check.sh` compares the recorded partitions and generates an explorer |
| [Finite support and testimony](support/README.md) | `bash experiments/support/check.sh` |
| [Waiver and notice](trial/README.md#replay) | Follow the replay instructions for the two representations |

[Schemas.lean](Schemas.lean) supplies shared definitions for trials 01–03. [Review.lean](Review.lean) depends on the external pension example described in [the research background](../docs/FRAMEWORKS.md).
