# Whose lost property?

Start with the [book with people](owners.parts). It composes the [§1 definition](owner.law), the [§§2–3 rules and premises tests](core.parts) and an [interpretation](parties.law) that connects them. The [reader example](../../examples/parts/lost.parts) adds [§6(b)](sale.law), a record and two independent questions about interpretation. The smaller [assessment](assessment.parts) also works on its own if another source already supplies the abandonment assessment, the return test per finder and the recipients of each item.

## Who counts?

In this example a person qualifies under [§1](SOURCE.md) by title or entitlement to possession. Both may hold. Each is evidence about a specific person and item. A right to possess differs from physical possession. The model takes both legal rights as given. It does not infer how they arose.

| Question | Watch | Key | Wallet |
| --- | --- | --- | --- |
| Original finder | Levi | Reuven | Levi |
| Title | Reuven | Shimon | Reuven, possibly also Shimon |
| Separate evidence of entitlement to possession | Reuven and Shimon | None | None |
| People qualifying under §1 | Reuven and Shimon | Shimon | Reuven, possibly also Shimon |
| What the finder did | Reported it to the police or the municipality | Either returned it to Shimon or Levi did | Handed it only to Reuven |

The watch and key have a common owner for this purpose. With joint title to the wallet, the watch and wallet have exactly the same §1 owners even though they have different title holders. Two grounds for Reuven count once. Two empty sets are equal and have no common member.

## Who got it back and who returned it?

Suppose Levi takes the key from Reuven without permission and returns it to Shimon. Reuven found it and has made no police report. Compare the same facts with a handover by Reuven himself. Assume the low-value exception is inapplicable.

| Question | Reuven returns it | Levi returns it independently |
| --- | --- | --- |
| `returned_to(ראובן,מפתח,שמעון)` | Yes | No |
| `returned_to(לוי,מפתח,שמעון)` | No | Yes |
| `owner_received(מפתח,שמעון)` | Yes | Yes |
| `finder_returned_to(מפתח,שמעון)` | Yes | No |
| `finder.met(ראובן,מפתח)` under the personal conduct test | Yes | No |

`returned_to(sender,item,recipient)` requires a handover by that sender to someone who qualifies under §1 for that item. `owner_received` accepts any sender. `finder_returned_to` asks whether the sender was the finder. The one-owner and all-owner tests keep the same sender throughout. Two people who each return an item to a different owner cannot together establish that one person returned it to everyone.

The example measures the original finder's own acts under [§2(a)](SOURCE.md). A prompt police report provides an independent route. The record represents who handed the key back. How Levi obtained it, whether he committed an offence, whether the finder is at fault and whether another person's act legally discharges the duty remain outside the book. A wider inquiry into discharge would need to consider the personal-performance exception in [Contracts Law §40](https://fs.knesset.gov.il/7/law/7_lsr_208381.pdf#page=4) and the conditions for application to non-contractual obligations in [§61](https://fs.knesset.gov.il/7/law/7_lsr_208381.pdf#page=7).

## Which police notice?

[Section 2](rules.law) and [§6(b)](sale.law) refer to the same member of [Institution](institutions.law), `@IsraelPolice`. The municipality is a second possible recipient in this example. The [notice record](notices.law) identifies the reporter, item and recipient. The timing assessment concerns the first report of finding for that exact triple. The duty assessment keeps the finder and item together even when the finder failed to act.

Levi found the watch. Suppose he has already given the police reasonable advance notice of a proposed sale, has made no return and owes the duty under §2(a). Change who received his prompt report of finding the watch.

| Report of finding | Police demand delivery from Levi | §2(a) performed | §2(b) permits delivery to police | §2(b) requires it | §6(b) conditions met |
| --- | --- | --- | --- | --- | --- |
| Police | No | Yes | Yes | No | Yes |
| Police | Yes | Yes | Yes | Yes | No |
| Municipality | No | No | No | No | Yes |
| Municipality | Yes | No | No | No | No |

Both provisions use `authority_request(IsraelPolice,שעון,לוי)`. Withdrawing one provision leaves the evidence available to the other. A report of finding and advance notice of a proposed sale have different content. Each needs its own evidence. A single communication might establish both.

The [§6(b) checks](sale.cases) assume one contemplated sale, take adequate advance notice as an assessment and treat demands as directed to the finder at review. They leave the conditions and manner of sale under §6(a) open. This example does not identify local stations, officers or authority to act on behalf of the police.

## Who can demand delivery under §3?

Reuven found Shimon’s key on Levi’s premises. The [record](../../examples/parts/lost-record.law) varies who demanded it from Reuven. Both demands concern the same key and the same finder.

| Under [§3](SOURCE.md) in this model | Levi asks | Shimon asks |
| --- | --- | --- |
| Reuven must notify Levi | Yes | Yes |
| Reuven must deliver to Levi | Yes | No |
| Reuven must deliver to Shimon | No | No |

The [premises tests](premises.law) take the person controlling the place at the time of finding as given. They check that the same person made the demand and is distinct from the finder. The [duty](rules.law) binds that person as the recipient. Shimon's title matters separately under §2.

The example treats a demand as addressed to the original finder. It allows several occupiers and tests each separately. It leaves demands through intermediaries and priority between competing recipients open. Receipt by an occupier is enough for the deemed-finder test even without a demand. A completed handover establishes receipt. Separate evidence of receipt establishes no particular sender.

## Which owners count for §2(a)?

The assessment of presumed abandonment for low value also concerns an individual owner. The facts alone leave a choice about how these person-level answers apply to the item. The example exposes two separate hypotheses for each question. Neither pair purports to settle the law for joint owners.

| With joint title to the wallet | Return to any owner suffices | Return to all owners required |
| --- | --- | --- |
| Presumption for any owner suffices | Duty inapplicable | Duty inapplicable |
| Presumption for all owners required | Duty fulfilled | Duty unmet |

Only Shimon is presumed to have given up the wallet. Reuven received it. Consequently `each_returned_or_presumed(ארנק)` is true even though neither `returned_to_all(לוי,ארנק)` nor `presumed_for_all(ארנק)` is true. This is a separate question. It has no effect on the duty calculation. All three tests require at least one qualifying person.

Try the following after `lake build law`.

```sh
law=.lake/build/bin/law
b=examples/parts/lost.parts
"$law" why "$b" 'owner(שעון,ראובן)'
"$law" why "$b" 'common_owner(שעון,מפתח)'
"$law" ask "$b" 'same_owners(שעון,ארנק)'
"$law" readings "$b" --on 'finder.met(לוי,ארנק)' --issue return
"$law" readings "$b" --on 'finder_duty(לוי,ארנק)' --issue presumption
"$law" forget "$b" finder.met title.person
"$law" why "$b" 'owner_received(מפתח,שמעון)'
"$law" forget "$b" owner_received handover.sender
"$law" forget "$b" finder.met handover.sender
"$law" why "$b" 'occupier_request(לוי,מפתח,ראובן)'
"$law" forget "$b" must_hand_to_occupier delivery_request.requester
"$law" why "$b" 'finder_reported(לוי,שעון,IsraelPolice)'
"$law" forget "$b" must_hand_to_authority reported.recipient
"$law" ask "$b" 'sale_notice_condition(לוי,שעון)'
```

## Scope and checks

The [rules](rules.law) fix the roster. The [sample](sample.law) fixes one original taking per item. The list of takings is complete. An unlisted right, return, report, timing judgment or presumption stays open. The [reader record](../../examples/parts/lost-record.law) explicitly answers those questions or names what remains disputed. Missing evidence about a person in the roster differs from evidence about someone outside it. To consider another person, extend the roster.

A prompt first police report by the finder also fulfils an applicable duty. A late report can still trigger §2(b). The record of premises, demands and separately reported receipts is complete. An unassessed handover can still leave receipt pending. Section 3 records when the occupier is deemed finder. The example stops before following any later duties. It gives no account of ownership shares, joint representation, changes of rights over time or liability.

The [person-level checks](owners.cases) vary the rights, participants, item and readings independently. The [duty checks](lost.cases) vary the reporter, recipient and person addressed by a demand. The [Lean replay](../../Tests/Composition.lean) passes the abandonment, return and receipt answers back into the smaller book with the same report and demand evidence. It compares the §§2–3 conclusions and grounds on all 1,024 settings of the example.
