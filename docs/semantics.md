# What does a lawbook decide?

Suppose the answer is **always**. What have we established?

* In [companies](../cases/uk-subsidiary/rules.law), `permitted(m,h)` says that member *m* fits an exception in a test of whole ownership.
* In [lost property](../cases/il-lost/rules.law), `may_hand_to_authority(f,i,IsraelPolice)` gives the finder an express permission.
* In [filing](../examples/duties/filing.parts), `joint.compliant(b)` says that bundle *b* meets every applicable requirement submitted to the test.

Only the second question asks for a grant of permission. Using any of these answers as authority to perform an act requires understanding the question first.

## Where the meaning comes from

| Layer | What it fixes | Example |
| --- | --- | --- |
| [Logic](kernel.md) | Which records make a tuple or a particular ground true | All conditions on the same notice read the same value. |
| [Objects and roles](definitions.md) | Which occurrences count as the same subject and which distinctions the model can express | One watch identifies one taking by a finder. Several people can qualify as owners. A second finding of that watch needs its own identity. |
| [Shared definitions](../library/README.md) | A particular relationship between questions, with typed inputs and a testable contract | A duty is met when it applies and the conduct conforms. A voluntary act leaves both performance statuses false. |
| [Particular rules and readings](formalization.md) | What triggers the duty, which conduct counts, how exceptions work and what follows | Returning the item or reporting it promptly counts. A late report can trigger another duty. |

The [type checker](types.md) can require an `Obligation` where a library expects one. It cannot tell which of two obligations to the same person concerns this parcel. Use a **client contract** or an example that would fail if their roles were exchanged. A name in a translation has no effect on the answer.

For a fixed book, switches and question, the answer is the set of admissible records in which the question holds. A record can describe a whole history. A rule can itself compare alternative records. `never` means the set is empty. It can mean a failed condition, a missing positive entry in a closed register, or that none of the encoded grounds applies. An omitted open input and an answer outside a provider's coverage can remain unsettled. A missing mandatory input prevents evaluation.

### What does a decision settle?

A court can find that a duty exists. It can also create a duty. Both are
facts a later rule might need. In the metatheory's
[hearing model](https://github.com/formal-law/normative-metatheory/blob/57671adcefe5c0ccbc183505cf2b32eb6f0e4bf5/Normative/Hearing.lean#L65-L78),
two systems record the same recognized verdict. One leaves the duties
in place. The other replaces them with the awards. Their resulting
dockets agree exactly when the awards match the previous duties.

In a book, give the issued finding and the live duty separate names if
an appeal, release or other question needs to tell them apart. Spell
out the effect of the decision. A predicate can be the conclusion of one
rule and a premise of the next without changing its meaning. See the
[depot example](types.md#same-arguments-different-questions) for how to
check what one answer tells us about another.

## What each example establishes

Read each row as one observation of the linked model. The links give the evidence assumptions, the source excerpts and the limits of the reading. Some relations take no arguments because the record fixes the proceeding, transaction or decision.

### Who owes what, and what can they do?

| Book and question | What a positive answer establishes | What else to check |
| --- | --- | --- |
| [Lost property](../cases/il-lost/REVIEW.md) · `finder_duty(f,i)` | The finder owes the return-or-report duty for this item. | `owner(i,p)` includes a right to possession. `finder.met(f,i)` depends on the selected readings of §2(a). An unmet duty alone supplies no sanction. |
| [Hearsay](../cases/us-hearsay/REVIEW.md) · `instruct(s)` | For this statement the court owes a response requiring two acts. | Admission, admissibility for each purpose and the court's actual response are distinct. |
| [Collision rules](../cases/colregs/REVIEW.md) · `give_way(x,y)` | Vessel *x* owes a duty to *y* in this encounter. | Direction matters. The outcome of a maneuver would need observations of conduct. |
| [Recusal](../cases/us-recusal/REVIEW.md) · `disqualified()` | A selected ground requires this judge to step aside. | Ownership, knowledge, cure and waiver have separate tests. The book leaves actual withdrawal open. |
| [Preemption](../cases/us-preemption/REVIEW.md) · `preempted()` | No single action satisfies both standards across the admitted brand labels. | `conflict()` asks about just the current label. |
| [Overtime](../cases/me-overtime/REVIEW.md) · `protected(w)` | At least one available reading leaves this worker outside the exemption. | `overtime(w)` uses the selected reading. Hours and pay require further facts. |

### What has legal effect?

| Book and question | What a positive answer establishes | What else to check |
| --- | --- | --- |
| [Gifts](../cases/il-gift/REVIEW.md) · `נגמרה(ד)` | Transfer and presumed consent complete this immediate gift. | `רשאי_לחזור_בו(ה,ד)` concerns one promise. `רשאי_לחזור(ד)` asks about at least one. Exercise of that power is a further event. |
| [Agency](../cases/il-agency/REVIEW.md) · `bound(a)` | The act binds the principal. | Authority, later ratification and protection of another person's acquired right can differ. |
| [Contracts](../cases/il-contracts/REVIEW.md) · `can_revoke(o)` | The offeror's notice meets the withdrawal test for this offer. | The offeree's `can_retract(o)` has a different cutoff. The book stops short of deciding formation. |
| [CISG](../cases/cisg-formation/REVIEW.md) · `concluded(d)` | The modeled written acceptance produces a contract on day *d*. | Dispatch and receipt have separate jobs. Within-day ordering is unavailable. |
| [Nullity](../cases/uk-nullity/REVIEW.md) · `order()` | A ground supports an order. | `final()` records finalization. `married(t)` tests status at a particular time. |
| [Land charges](../cases/uk-land-charges/REVIEW.md) · `binds(c,p)` | The charge survives the two modeled challenges by this purchaser. | A different purchaser can have a different answer. General validity remains open. |
| [Subsidiaries](../cases/uk-subsidiary/REVIEW.md) · `wholly(s,h)` | The membership test for whole ownership succeeds. | Check certification of the roll. Even an empty certified roll passes the member test. |
| [Survivorship](../cases/survivorship/REVIEW.md) · `survived(x,y)` | The English example treats *x* as surviving *y*. | The [expanded model](../examples/parts/survival.parts) separates actual order, established order and deeming. |

### What amount, decision or change follows?

| Book and question | What a positive answer establishes | What else to check |
| --- | --- | --- |
| [Flights](../cases/eu-flight/REVIEW.md) · `entitled(f)` | The passenger has a compensation claim. | Missing distance can leave every amount absent while entitlement holds. |
| [Appropriation](../cases/de-appropriation/REVIEW.md) · `redeemed_first(d)` | This debt has first priority for this payment. | Multiple debts can tie. The allocation assembly separately checks amounts and precision. |
| [Knesset](../cases/il-knesset/REVIEW.md) · `amendment()` | All three tallies clear the special threshold. | Whether the proposal needs that threshold and whether it became law are separate questions. |
| [Contingent election](../cases/us-contingent-election/REVIEW.md) · `president(c)` | A modeled electoral or House route selects this candidate. | A tie at the shortlist boundary can require outside resolution. Check the ground. |
| [Tidewater](../cases/us-tidewater/REVIEW.md) · `judgment()` | A majority supports the result. | `reasoned()` can still be false. Counting justices differs from counting grounds. |
| [Amendments](../cases/us-amendment/REVIEW.md) · `operative(a,t)` | The article is valid at this date and survives the lapse and repeal tests. | The particular prohibition has an additional waiting period. |
| [HTTP](../cases/http-preconditions/REVIEW.md) · `respond(r)` | The ordered checks select this outcome for the request. | `perform` leaves the method's eventual result open. `undetermined()` detects a gap. |
| [Chess](../cases/chess-castling/REVIEW.md) · `right(w,t)` | The castling right survives on this wing at this time. | A temporary obstacle can still make `may_castle(w,t)` false. |

## When can answers from different rules be combined?

Start with a question. For **joint compliance**, bind the same decision maker, object, time, relevant counterparties and set of candidate acts. Give each requirement an identity independent of its grounds. Translate each rule's test into a question about the **same candidate**. One action meeting both tests is a stronger requirement than one witness per test.

The [three worked assemblies](../examples/duties/README.md) show how to check the translation. Different demands on a single watch can compete. A demand on a watch and another on a key need separate decisions under the example's assumptions. If a courier has capacity for one item in total, the unit of choice changes again. Each candidate must then describe a plan for all the items.

Other questions need different correspondences. To compare an amendment, align the [records and results](amendments.md). To ask about equal treatment, align the [facts the decision may use](properties.md). To interpret a register as a system of live claims, identify the [observations and transitions](realization.md) that carry that reading. Shared spelling alone establishes none of these correspondences.
