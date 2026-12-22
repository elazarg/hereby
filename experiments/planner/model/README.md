# Two laws modelled again

Each law here has a published version in the register and a copy in
which people and things are participants of the rules. The pairs are
meant as raw material for teaching a language model how to model a law:
what was wrong, what replaced it, why, and which check found it.

| Copy | Sections | Compared with the published rules |
| --- | --- | --- |
| `used-car.law` | 1 to 3, 9(a) | `compare.mjs JOURNAL`: 196,608 answers, all equal |
| `bailees.law` | 1 to 6, 8, 9, 13, 14 | `compare-bailees.mjs JOURNAL`: 312,064 answers, all equal |

Equal answers show that nothing was lost. They do not show that either
version is right. A second language model compared each copy with the
statute as well, and what it left open is in [`GAPS.md`](../GAPS.md).
No lawyer has checked them.

## What changed, and why

| Before | After | Why |
| --- | --- | --- |
| One “case” holds one buyer, one car, one garage or insurer | A person, a vehicle and an item of information are fields | The old rules could not say what each owes when a garage and an insurer are both involved. |
| “the garage or the insurer” in a phrase | Two terms, each a relation to a vehicle, and two grounds | “Or” belongs to the rule. |
| “seven years have not passed since the repair”, a yes-or-no fact | The duty has a length and a starting date | The amount and the event are what the statute fixes. Whether time has passed is a question for a calendar. |
| Three facts of a “holding”: paid, borrowed, incidental | Each is a relation between a person and a property | One person can keep two things on different terms. |
| “the owner” in a phrase about notice | The person for whom the keeper holds the property | Section 13 defines the owner by that relation. |

## Mistakes made on the way

| Mistake | Found by |
| --- | --- |
| A rule said “for the expenses of handing over the information”, and nothing in it tested that | A second model without the notes |
| “indicates the condition” where the statute says “can indicate” | The same model |
| “out of the compensation or indemnity”, although the rule had no such thing | Rereading each phrase against the first rule in `ANNOTATING.md`. The screen missed it. |
| “The person is a garage that …” | The owner of the project. The kind of a field is not its name. |
| Handing a thing back to its owner counted as giving it to another person | A second model without the notes |
| The owner paid for an action that nobody checked the keeper had taken | The same model. The published rules put both in one fact. |
| “The holder holds the information”: in Hebrew the noun and the verb are one word. Both words were ours. The statute says “in their hands”, and lists garages and insurers separately. Following it removed the holder from that rule. | The owner of the project |
| Facts left out of a comparison had opposite defaults in the two versions | The comparison itself |

## What to do

1. List who and what the section talks about. Each is a field, unless
   nothing else depends on it.
2. Write relations between them, one per fact. An input may be a long
   question if somebody outside really has to answer all of it at once.
3. Write phrases last. Run `screen.mjs`, then read the sentences for
   anything the rule could not answer.
4. Compare with the older rules on every combination of facts, and add a
   case that the older rules could not express.
5. Have somebody who has not seen your notes compare the rules with the
   statute.
