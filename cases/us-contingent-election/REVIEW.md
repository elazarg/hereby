# Election by electors, states or senators

## Scope

Read [Amendment XII](SOURCE.md) as counting people for the electoral shortlist, states in the House and individual senators in the Senate. Each record describes one election and at most one vote per state. [The data notes](DATA.md) record choices between conflicting tallies. Candidate eligibility is stipulated.

## The first House ballot

For 9 February 1825 the House tellers reported the totals. The author reconstructs the vote of each delegation using the Congressional Research Service list in [the data notes, §2](DATA.md#2-house-vote-9-february-1825). The Journal excerpt gives only totals. The reconstruction accounts for all 24 states once each and agrees with the three totals.

The key for `ballot` is state and candidate on this ballot. A recorded selection rules out any other candidate for that state. In the [historical scenario](house.cases) all states are taken to be represented. In the hypothetical rolls the author supplies a complete absence list by state, so silence in `absent` means represented. Silence in a complete ballot table means no selection. Use a finding when an entry could be missing from either list.

| New York on an otherwise fixed roll | Admissible settings | `president(Adams)` | Direct ground |
| --- | --- | --- | --- |
| No selection in a complete hypothetical roll | One | Never, 12 of 24 | None |
| Recorded vote for Adams | One | Always, 13 of 24 | `12 House of Representatives` |
| Vote for Adams in doubt | Both values of `york` | Exactly when `york` | Same ground, conditional |

Reopen the choices of Adams and Jackson together with New York's absence. Six of eight assignments survive. Selecting both candidates is excluded regardless of attendance. A recorded selection for an absent state is admitted but contributes no vote. Quorum holds throughout. Only a represented New York choosing Adams gives him the House ground. Jackson never wins. With the Adams entry fixed, reopening only the Jackson entry forces it false and preserves the result.

The [client contract](roll.contract) checks the reported totals and sole winner separately. A copy that marks New York absent while retaining its selection still matches all three totals. It loses the decisive vote and fails only `recorded_winner()`. The complete hypothetical roll with no New York selection fails both checks. A swap of two other selections preserving the totals and winner can pass both. This is a check on a historical reconstruction. The book prescribes no action for an officer facing an incomplete return. The [reader catalogue](../../views/catalogue.py) has no published edition of this case.

## Other evidence and checks

Tally lines supply the whole denominator including nonvoters. An unlisted line has zero votes. In [the Senate records](senate.cases), 33 votes out of 56 suffice with five present nonvoters and fall short with four. When the votes alone cannot settle quorum, omission of the attendance count leaves it unsettled. Majority always uses the whole number.

In [the cutoff cases](tie.cases), a tied group may fit or straddle the last place. The latter requires an outside decision. Separate answers for tied names do not define a coherent tie-breaking procedure.
