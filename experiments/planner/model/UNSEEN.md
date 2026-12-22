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
