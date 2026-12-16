# Can the registrar tell whether Jo knows?

Cy has released Jo from a filing duty. Di has not. The registrar knows this. Jo has received the report and knows it too. **Does the registrar know that Jo knows?** Change only whether the registrar gets an acknowledgment. The actual filing obligations, the report and what each person knows about the release stay fixed. The answer changes.

This experiment uses the [filing book](../filing/office.book). Exactly one of Cy and Di has released the claim. Jo must file for the other person by the deadline. Filing for the person who released the claim is forbidden. There are four possible initial situations, one for each combination of who released the claim and whether the report arrived.

| At the point where Cy released the claim and Jo has the report | No acknowledgment system | Reliable acknowledgments |
|---|---|---|
| Both know that Cy released the claim | Yes | Yes |
| Jo knows the registrar knows it | Yes | Yes |
| The registrar knows Jo knows it | No | Yes |

The registrar always sees the release. With acknowledgments the registrar also sees whether Jo got the original report. Jo sees just the book's `visible release` tuples. A missing report leaves both releases possible at this stage. [Check.lean](Check.lean) compares a client-defined operator for “both know” with the two orders of nested knowledge.

## What can they guarantee together?

The two agree on a plan in advance. The plan, possible situations, protocol and budget are shared. Each decision can use only what its maker sees.

1. The registrar waits or resends the truthful report. Resending costs nothing. Under the duplicate ban, attempting a resend after receipt breaches the protocol even if the attempt fails. Jo sees the report if it arrives. The attempt itself is private.
2. Jo can file immediately or, if a report is missing and inquiries are allowed, pay one credit for a reliable copy tomorrow.
3. Jo remembers whether a copy was requested and sees the available report. Filing costs one credit per recipient. Success requires an affordable compliant filing and no earlier breach in **every** possible situation and delivery outcome.

With all four situations possible and duplicates barred, the [executable comparison](Check.lean) gives the following results.

| Acknowledgments | Resend channel | Paid copy available | Credits | Due | Guarantee |
|---|---|---|---:|---|---|
| No | Reliable | No | 1 | Tomorrow | No |
| Yes | Reliable | No | 1 | Tomorrow | Yes |
| Yes | May drop | No | 1 | Tomorrow | No |
| Yes | May drop | Yes | 1 | Tomorrow | No |
| Yes | May drop | Yes | 2 | Tomorrow | Yes |
| Yes | May drop | Yes | 2 | Today | No |

Without acknowledgments the registrar cannot safely resend for either release. Lifting the duplicate ban permits resending in both cases. With acknowledgments and reliable delivery, exactly **three** resend policies win in the second row. One resends every missing report. The other two resend only for a particular release.

For instance, agree to resend a missing report only when Cy released the claim. If Jo still has no report, Di must have released the claim. Jo files for Cy. A possible drop defeats that inference. In the fifth row Jo can instead request a copy after silence, then use the remaining credit to file. A day less or a credit less defeats this fallback.

Keep delivery reliable and let the registrar privately choose between the two selective plans. Each works if agreed in advance. The test checks Jo's actual recommendation after silence for each plan, then combines their possible outcomes. **No single response to silence works across both plans.** Reliable delivery alone is insufficient.

### A control for accidental disclosure

Turn off resending and paid inquiries. Give Jo each of the four situations separately and Jo can always file correctly. Give Jo the pair of situations matching the registrar's private observation and again Jo can always file correctly. Combine the four and Jo cannot. Choosing a new filing policy for each private observation would silently tell Jo which release occurred.

The [round operator](../../Law/Modal/Intervention.lean) carries every outcome of one policy into the next decision together. Only the next actor's observation can distinguish them. See [what the library proves](../../docs/semantics/operators.md).

## Replay

Run from the project root.

```sh
lake build Law.Modal.Strategy Law.Modal.Procedure Law.Protocol Law.Hebrew
lake env lean --run experiments/handoff/Check.lean
lake env lean --run experiments/handoff/Check.lean --matrix | python3 -B experiments/handoff/compare.py
```

The matrix crosses two deadlines, two acknowledgment policies, two duplicate policies, three resend channels, two inquiry policies and two budgets with all 15 nonempty subsets of the four situations. Each subset is a separate assumption shared before the actors choose their plan. **1,209 of 1,440** cases admit a guarantee. This is a count for this grid, with no probabilities assigned.

Lean takes observation tuples and compliant bundles from checked books. The host protocol supplies communication, memory, the duplicate ban and prices. [Python](compare.py) independently enumerates complete registrar and clerk policies and replays each against every relevant delivery outcome. It calculates the required recipient directly from the release. The comparison checks the encoding by execution. Both implementations share the stated modeling assumptions.

The test also replays the registry and referral procedures from [trial 6](../../trials/06/RESULTS.md) at each bound from zero through the number of steps, seeking knowledge and permitted closure separately.
