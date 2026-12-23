# An unseen law

The Restoration of Lost Property Law, 1973, was modelled to find out
whether what we learned from two laws carries over to a third. No
annotator, sample or test of this experiment had used it.

## Decided before anything was run

* The grammar of the planner is frozen. If a rule cannot be printed, that
  is a result.
* Two writers who saw only the statute wrote 100 pairs of cases:
  `cases/lost-property.json` (sections 1 to 4) and
  `cases/lost-property-more.json` (sections 5 to 8 and 12).
* The rules were written from the statute without opening those cases, and
  without opening the published rules of this law. The first draft was
  finished before either writer reported. Their reports, which name the
  open questions and a few answers, then reached the author of the rules.
  Nothing but the notation was changed after that and before the first
  score.
* Somebody who sees neither the rules nor the expected answers puts the
  facts into the words of the model.
* The first score counts. It is recorded below before any repair, and
  each repair says what was wrong.
* Cases are not edited to fit.

## The first score

The first draft gave the expected answers in 92 of 100 pairs. `p17` counts
as right: its question could only be put the other way round. In all
twelve disputed pairs the draft gave one of the two readings.

| Pairs | What was wrong |
| --- | --- |
| `p07`, `p08`, `p09` | One mistake. The duty to return or notify never ended when the police were told. |
| `q21` | A finder who has become the owner may sell. The rules knew only the sales that section 6 allows. |
| `q26` | A demand for the money from a sale was not a demand for the thing it replaced. |
| `q32` | “Is the finder as of a date” was meant as the day they became the finder. The translator took it for any later day. The words were at fault. |
| `q35`, `q36` | They turn on what the parties to a deposit agreed. Section 7(b) leaves that alone, and the model only knows that they agreed on something else. |

No miss was about two people, things or events taken for one another,
although a third of the pairs try that.

**The engine was too small for 22 records.** It lists all combinations of
the members of a rule, and the draft had rules with four dates each. Of
the first records of the 100 pairs it refused 22 as too large. The score
therefore comes from `tables.mjs`, which joins the facts instead.

**Printing:** all 27 definitions could be printed in Hebrew with the grammar as
it was, and 26 in English. One pair of English duties had the same words.

## A second score, on cases for what was still untested

After the repair, 84 of the 254 parts of the rules could be left out
without changing the answer to any case. A third writer saw the statute
and a list of situations that those parts are about, and wrote 67 more pairs
(`cases/lost-property-parts.json`). They were translated blind and scored
before anything was changed: **66 of 67**. In all five disputed pairs the
rules gave one of the readings.

The miss is `r40b`. It asks whether somebody who bought the thing from its
new owner owns it. That is the law of sale, and the model has no word for it.

This score says less than the first one. The rules had been repaired by
then, and the situations were chosen by looking at the rules, though the
answers were not.

## A third round

Twenty more pairs (`cases/lost-property-last.json`) for the 14 parts that a
wrong count had left us with. Translated blind and scored first: **19 of 20**.
The miss is `s14`, which asks in place of which thing some money may be
redeemed. The model can only say that it may be.

The count was wrong because one of three shares was asked for by a number that
does not exist, and an empty share passed. With all shares, 230 of the 254
parts are tested. `lost-property.untested` says why each of the others is not.

## Compared with the published rules

The published rules of this law know one find of one thing and take every
period as a yes-or-no fact. On 9,000 random records of that kind the two agree
on every answer, apart from two differences named in
`compare-lost-property.mjs`. One more had been a mistake of ours: under another
statute's rules on returning things, the finder lost the duty to hand the thing
to the police and kept the permission. No case had asked.

## What a reader found

Then an agent that had seen neither the cases nor our notes compared the rules
with the statute, clause by clause. It listed 22 points, 16 of them as clear.
We wrote 16 pairs for 15 of the clear ones (`v01` to `v16` in
`cases/lost-property-review.json`) and ran them. **The rules got none of the 16
right.**

At that moment they gave the expected answers in 183 of 187 pairs, and agreed
with the published rules on 99,000 answers.

Nearly all of the 16 are about the order of events:

* A duty does not end when it is done (`v03`, `v04`, `v06`, `v12`).
* Something counts although it came too late: a demand by the police or a
  handover after the finder had become the owner (`v05`, `v08`, `v09`, `v10`).
* Something counts although it came too early: a return, a demand or the owner
  turning up before the find it is held against (`v02`, `v11`, `v15`).

The writers of the cases changed one fact at a time and kept the order of events
natural. Two people and two things were in their brief. Two orders of the same
events were not.

**The repair.** A finder is now a finder from one day and can stop being one, and
compliance with section 2 is judged as of a day. All 16 pairs then came out
right, and no other answer changed except the reading of `r17`.

**A second reader**, who was not told of the first, compared the repaired rules
with the statute. It had 12 points: six clear, three clear but far-fetched,
and three arguable. We repaired five of them (`v24` to `v29`, all wrong before). A
third reader would probably find something too. The finds were fewer and
rarer the second time, and that is all we can say.

**A review by another model** then found two more mistakes that both readers and
all the cases had missed.

* A suitcase is left in a hotel on 1 January, and somebody takes it on the 2nd.
  Whether they had to return it on 10 January depended on whether its owner
  asked for it in February. The definition of lost property had forgotten since
  when the thing was lost property.
* After the police gave a dog back to its finder, one definition said that they
  no longer had it, and another let them sell it.

Lost property now has a day, and there is one account of what the police have.
Nine new pairs (`v39` to `v47`) hold this in place. Six of them failed before.
`future.mjs` now looks for conclusions that later events can change.

**What is still wrong.** In the first two, whether a sale is lawful depends on
who owns the thing, and who owns the proceeds depends on whether the sale was
lawful. That is no circle, because each looks only at earlier days, and the
engine accepts the first repair. `tables.mjs`, which also works out the
calendar for the cases, finds all days before it compares them, and takes it
for a circle. So these two wait (`v37`, `v38`).

* A finder may still sell the thing under section 6 after the State has become
  its owner.
* The owner of the premises who is handed the proceeds, and not the thing, does
  not take the finder's place.
* That the Administrator General took charge of an absent person's property has
  no date.
* If the police first ask for the thing in the few days between the end of the
  two periods, and the finder refuses, nobody becomes its owner.

## What the experiment says

* **The grammar carried over.** Every rule could be printed in both
  languages without a new construction. Many of the sentences are hard to
  read, because the rule that money from a sale stands for the thing appears
  in each of them.
* **The way of modelling carried over in part.** Neither the cases nor the
  readers found a rule that confused two people or two things. The order of
  events was wrong in about a dozen places, and in two more that only a later
  review found.
* **Cases from the statute were not enough.** 187 pairs, 100 of them written
  before there were any rules, left 15 clear faults standing. A case tests
  what its writer thought of. Agreement with older rules shows nothing where
  those rules cannot tell the situations apart.
* **Reading the rules against the text found the most.** It also took less
  work than one round of writing and translating cases. It should come
  before the cases are counted, and again after each repair.
* **The tools did not scale at first.** The search for lost participants,
  the engine and our own evaluator all had to be changed or helped for a law
  with 46 definitions, now 48. The engine was too small for a few records, and
  has since been changed so that all of them fit. Printing the book in Hebrew takes
  a minute and a half. A third of that is one sentence, on when the State
  becomes the owner.

At the end: 228 of 234 pairs, with 47 of the pairs written after reading the
rules. 290 of the 340 parts are tested. Nobody with legal training has
checked any of this.
