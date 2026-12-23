# Three laws modelled again

Each law here is a partial copy of a published law, in which people and
things are participants of the rules. The first published rules knew only
one “case”. The pairs are
meant as raw material for teaching a language model how to model a law:
what was wrong, what replaced it, why, and which check found it.

| Copy | Sections | Compared with the first published rules |
| --- | --- | --- |
| `used-car.law` | 1 to 3, 9(a) | `compare.mjs JOURNAL`: 196,608 answers, all equal |
| `bailees.law` | 1 to 6, 8, 9, 13, 14 | `compare-bailees.mjs JOURNAL`: 312,064 answers, all equal |
| `lost-property.law` | 1 to 8, 12 | `compare-lost-property.mjs JOURNAL`: about 33,000 answers in 3,000 random records, equal except for two differences that the file names |

`JOURNAL` is a checkout of `lawbook-israel` at the entry `3563504` of its branch
`editions`. The rules published today grew out of these copies. They cover every section,
and two more readers who had not seen the earlier findings compared them with the statutes.
Their assumptions and open points are in the review notes of the `israel` repository
(`tests/civil`, `tests/usedcars` and `tests/lost`). The copies stay as they are, for the
examples and the cases.

The first two were repaired step by step, and the method came out of
that. The third was the test of the method. [`UNSEEN.md`](UNSEEN.md) has what
was decided beforehand, the scores before any repair, and what went wrong.

[`commercial-agency/`](commercial-agency/README.md) tests the [guide](../../../docs/modelling.md): two models
of a fourth law, one written with it and one without.

Equal answers cover only the cases that the older rules can describe.
They missed every mistake about two things, two owners or two events,
because the older rules know a single “case”. For those there are the
cases in [`cases/`](cases/README.md), written from the statutes alone and
put to the engine by `run-cases.mjs`. A second language model compared each copy with the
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
| An action needed for one thing let the keeper charge the owner of another. “May take the action” had forgotten for which thing. | A review by another model. The comparison, and the first cases from the statute, had missed it. `identities.mjs` now finds it. |
| One fire harmed two things, and each owner got the terms of the other. A loss is now of one thing, and the book says so. | The cases from the statute (`b10`, `b12`, `b14`) |
| One owner's right depended on whether another owner was warned, and nothing said so | The same review. Which answer is right is open (`b05`). |
| Two clauses had one label. The engine refused the book, and every check used a helper of ours that did not mind. | The same review |
| The helper took an unknown fact for a false one | The same review. The cases run on the engine, with unknown facts. |
| The “third party” in section 5(b) could be the keeper, and the “other person” in section 3 too. Nothing in the rule matched the word. | A third review by another model. `presumed.mjs` now lists such pairs. |
| A keeper who warned the owner in time was held liable, because nobody had recorded that they “took reasonable steps” to do so. The book now assumes that whoever gave notice took steps. | A translator of the cases who had not seen the rules (`b52`, `b53`). Our own translations had always put in both facts. |
| “All cases pass”, although half of the parts of the rules could be taken out without any case noticing | The same review tried it on one part. `unused.mjs` tries it on all of them. |
| Facts left out of a comparison had opposite defaults in the two versions | The comparison itself |
| A duty to return or notify that never ended, even after prompt notice | The cases from the statute (`p07` to `p09`) |
| Another statute's rules on returning things ended the duty to hand a thing to the police, and not the permission it rests on | The comparison with the published rules. No case asked, and `unused.mjs` can only take out a condition that is there. |
| A hotel could be the finder of its own suitcase, and a finder who had given the thing back could become its owner | `presumed.mjs` |
| A dozen duties that never ended, and events that counted although they came too early or too late | A reader who compared the rules with the statute. 187 pairs of cases had not shown one of them. |
| “3,000 random records” were about 300, over and over, because the random numbers repeated | One seed gave 55 differences that were all alike |
| A share of the parts that does not exist was reported as fully tested | Adding up the shares |
| Something that happened in February changed the answer about January. “Lost property” had forgotten since when. | A fourth review by another model. `future.mjs` now looks for it, and found the same mistake about garages in the used-car law. |
| Two definitions said whether the police have a thing, and disagreed once they gave it back | The same review |
| Our own evaluator compared two kinds of days, which the engine refuses | Repairing the garage |
| The program that runs the cases accepted an answer that no reading gives. With 31 unknown facts another one counted wrongly. Two people with fixed names passed for one. | The same review. `test_cases.mjs` now tries each of these. |

## Time

A law speaks of three things that are easy to mix up.

* **An event** happens on a day: a find, a handover, a demand. It is an input,
  and has its day as a field.
* **A state** starts with an event and may end with another: with the police,
  still the finder, lost property. It is always asked about as of a day. A rule
  that looks for an event and finds one has to say that it came by then.
* **A question** is asked about a day, and nothing later may change the answer.
  What is agreed or known in advance, such as the last day of a deposit, is an
  exception, and somebody has to say so.

So a definition that rests on a dated event and has no day of its own is
suspect: it is true before the event too. `future.mjs BOOK` lists those, and
`BOOK.timeless` says why one may stay. It then adds later events to random
records and asks again. The list is the stronger half. The random search did
not find the suitcase in about 37,000 tries, until there was a case with a
hotel and a finder to start from.

Keep one account of each state. If two rules need to know who has the thing,
they ask one definition. Build it from what happened, and leave what was
lawful to the rules that use it. That also keeps the definitions from going
round in a circle.

## What to do

[The modelling guide](../../../docs/modelling.md) says how to write the rules, for somebody new. This is the
work around them.

0. Have somebody write cases from the statute before there are rules:
   pairs that differ in one fact, with two of everything. Do not edit
   them to fit.
1. List who and what the section talks about. Each is a field, unless
   nothing else depends on it.
2. Write relations between them, one per fact. An input may be a long
   question if somebody outside really has to answer all of it at once.
3. Write phrases last. Run `screen.mjs`, then read the sentences for
   anything the rule could not answer.
4. Compare with the older rules on every combination of facts, or on
   random ones. This also finds conditions that are missing. Add a
   case that the older rules could not express.
5. Run `identities.mjs`. For each participant that a rule loses sight of,
   repair the rule, or record why it need not be the same one, with a
   case. Not every pair must be one: a garage can repair a car on one day
   and receive a report about it on another.
6. Run the cases on the engine (`run-cases.mjs`). What is too large for it
   is answered by `tables.mjs`, and the output says so.
   `test_tables.mjs` compares the two on random records. Where the statute can be
   read in two ways, record which reading the rules take.
7. Run `unused.mjs`. If a part of a rule can be taken out and no answer
   changes, get a case for it, or say in `BOOK.untested` why there is none.
8. Run `presumed.mjs`. If a sentence has two names for what could be one
   person, make the rule tell them apart, or say in `BOOK.presumed` why
   it need not.
9. Write down what the book assumes with `assume`, and nowhere else. The
   sentences then show it, and the engine refuses a record against it.
10. Have somebody who has not seen your notes compare the rules with the
   statute, clause by clause, and again after a repair. Do not leave it to
   the end: in the third law this found more than all the cases. Turn each
   point into a pair of cases before repairing it.
11. For every duty, ask what ends it. For every event, ask whether it still
   counts if it comes before the find, after the return, or after the day
   in question. Then run `future.mjs`.
