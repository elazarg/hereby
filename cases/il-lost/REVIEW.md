# Whose lost property?

Start with the [book with people](owners.parts). It composes the [§1 definition](owner.law), the [§§2–3 rules](rules.law) and an [interpretation](parties.law) that connects them. The [reader example](../../examples/parts/lost.parts) adds a record and two independent questions about interpretation. The smaller [assessment](assessment.parts) also works on its own if another source already answers the four item-level questions.

## Who counts?

In this example a person qualifies under [§1](SOURCE.md) by title or entitlement to possession. Both may hold. Each is evidence about a specific person and item. A right to possess differs from physical possession. The model takes both legal rights as given. It does not infer how they arose.

| Question | Watch | Key | Wallet |
| --- | --- | --- | --- |
| Original finder | Levi | Reuven | Levi |
| Title | Reuven | Shimon | Reuven, possibly also Shimon |
| Separate evidence of entitlement to possession | Reuven and Shimon | None | None |
| People qualifying under §1 | Reuven and Shimon | Shimon | Reuven, possibly also Shimon |
| What the finder did | Reported it to police | Possibly returned it to Shimon | Handed it only to Reuven |

The watch and key have a common owner for this purpose. With joint title to the wallet, the watch and wallet have exactly the same §1 owners even though they have different title holders. Two grounds for Reuven count once. Two empty sets are equal and have no common member.

## What follows for §2(a)?

A handover must concern this item, come from its finder and reach a qualifying person. The assessment of presumed abandonment for low value also concerns an individual owner. The facts alone leave a choice about how these person-level answers apply to the item. The example exposes two separate hypotheses for each question. Neither pair purports to settle the law for joint owners.

| With joint title to the wallet | Return to any owner suffices | Return to all owners required |
| --- | --- | --- |
| Presumption for any owner suffices | Duty inapplicable | Duty inapplicable |
| Presumption for all owners required | Duty fulfilled | Duty unmet |

Only Shimon is presumed to have given up the wallet. Reuven received it. Consequently `each_returned_or_presumed(ארנק)` is true even though neither `returned_to_all(ארנק)` nor `presumed_for_all(ארנק)` is true. This is a separate question. It has no effect on the duty calculation. All three tests require at least one qualifying person.

Try the following after `lake build law`.

```sh
law=.lake/build/bin/law
b=examples/parts/lost.parts
"$law" why "$b" 'owner(שעון,ראובן)'
"$law" why "$b" 'common_owner(שעון,מפתח)'
"$law" ask "$b" 'same_owners(שעון,ארנק)'
"$law" readings "$b" --on 'finder.met(ארנק)' --issue return
"$law" readings "$b" --on 'finder_duty(ארנק)' --issue presumption
"$law" forget "$b" finder.met title.person
```

## Scope and checks

The [sample](sample.law) fixes one original taking per item and the people who may be involved. The list of takings is complete. An unlisted right, return, report, timing judgment or presumption stays open. The [reader record](../../examples/parts/lost-record.law) explicitly answers those questions or names what remains disputed. Missing evidence about a person in the roster differs from evidence about someone outside it. To consider another person, extend the roster.

A prompt first police report by the finder also fulfils an applicable duty. A late report can still trigger §2(b). Premises, demands and the occupier's receipt use a complete record. Section 3 records when the occupier is deemed finder. The example stops before following any later duties. It gives no account of ownership shares, joint representation, changes of rights over time or liability.

The [person-level checks](owners.cases) vary the rights, participants, item and readings independently. The [item-level checks](lost.cases) test downstream consequences. The [Lean replay](../../Tests.lean) passes the four derived answers back into the smaller book and compares its conclusions and grounds on all 256 settings of the example.
