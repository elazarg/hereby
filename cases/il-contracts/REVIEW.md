# Withdrawal by notice

## Scope

Was the offeror's or the offeree's withdrawal in time under [§§3 and 10](SOURCE.md)? Each offer identifies one pair of parties and an offer already delivered. The two tests run independently on the same acceptance by notice. Giving acceptance sets the offeror's cutoff. Receipt sets the offeree's. Neither answer decides whether a contract formed.

## Evidence

The [scenarios](contracts.cases) are hypothetical. The author stipulates complete offer terms and records of notices received by the parties during ticks 1–4. A fixed deadline or an irrevocability term bars withdrawal of the delivered offer. Each acceptance has exactly one time of giving and one time of receipt, in that order or simultaneous.

For withdrawals, the key is the offer, the direction of the notice and the tick of receipt. `offer_notice` records delivery to the offeree. `acceptance_notice` records delivery to the offeror. Each direction permits at most one receipt per offer. The author accounts for every delivery in this interval, so an unlisted row means no such delivery. A file of messages submitted by one party alone would need an explicit finding for each disputed receipt. The statutory excerpt supplies no completeness guarantee.

## Challenge the sale receipt

The offeree gives acceptance at 2 and the offeror receives it at 3. In each of the following [checks](contracts.cases) the offeror's withdrawal reaches the offeree at 2, too late for §3(a). Only the evidence for the offeree's withdrawal changes.

| Evidence for `acceptance_notice(מכר,3)` | Admissible settings | Permission under §10 | Direct ground |
| --- | --- | --- | --- |
| No entry in the complete log | One | Never | None |
| Confirmed delivery | One | Always | `10 No later than receipt [t=3, u=3]` |
| Entry in doubt | Both values of `together` | Exactly when `together` | Same witness, conditional |

Reopen the sale receipts at 2, 3 and 4 together. Four of eight assignments survive. No notice and a notice at 4 both leave the offeree without permission. Delivery at 2 or 3 gives the same permission through distinct witnesses, `[t=2, u=3]` and `[t=3, u=3]`. The other four assignments contain multiple receipts and violate the record assumption.

The [client contract](receipt.contract) checks that a disputed receipt at 3 allows both delivery with permission and no delivery without permission. A clerk can file the disputed row under the lease by mistake. Both settings remain admissible, but the sale loses its positive branch and `at_receipt()` fails. Conversely, a confirmed receipt at 3 leaves no negative branch and fails only `no_notice()`. The test “The same notices concern either the sale or the lease” also checks that permissions follow the correct offer.

In the [reader](../../examples/parts/contracts.parts), the sale has a confirmed receipt. Both [English and Hebrew](../../views/contracts) distinguish giving acceptance, receiving it and the time of withdrawal. The two projected rules use a strict comparison for §3(a) and an inclusive one for §10.
