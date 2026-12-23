# Does the guide help?

Two language models each modelled the Commercial Agency Contract Law of
2012, which was new to the project. One had [the guide](../../../../docs/modelling.md) and the
language manual, the other only the manual. Neither saw the cases. This is
one law and one try of each, so it shows what can go wrong, and not
how much the guide is worth.

## The cases do not tell them apart

Somebody who had seen neither version wrote 40 pairs of cases from the text.
Translators who had seen neither the rules nor the expected answers wrote the
facts from each version's notes.

| `score.py VERSION first`, then `corrected` | With the guide | Without |
| --- | ---: | ---: |
| Facts as first translated | 6 | 5 |
| Facts corrected, rules unchanged | 39 | 39 |

The corrections were made by somebody who knew the expected answers. They
show that the rules can give those answers, and not that a newcomer would
get them. In three pairs one answer was marked as disputed beforehand, and
any answer counts there. The missing pair, `c39`, is a contract that promises more
than the legal maximum. Neither version can say it, and both say so in their notes.
[Doubts about the cases](doubts-before-scoring.md) were written before the scores.

**One forgotten fact lost about half of the pairs.** Both translators left out that the
supplier markets the goods, in 36 of 40 pairs. The answer was a plain
“never” each time, since both versions take an omitted row as a no.

## Reading against the text does

A reader who was not told which version had the guide compared both with the
statute. Each point has a record in `readings/`, and all were run again
by somebody else.

| | With the guide | Without | Both |
| --- | ---: | ---: | ---: |
| Clear fault | 2 | 4, two of them with one cause | 1 |
| Wrong answer after an easy omission | 6 | 1 | 2 |
| Two readings of the text | 1 | 1 | 2 |
| Limit stated in the notes | 1 | 0 | 0 |

* **With the guide, the order of events is handled better.** Notices and agreed
  terms have dates and are kept apart. Without it, an old notice that ended nothing
  blocks every later one, and an end date agreed in 2022 already binds in 2021.
* **With the guide, there is more to forget.** The record must supply each
  anniversary and the date of each term. If one is missing, the answer is wrong
  and usually nothing says so. The other version counts the years itself.

The reader found the version with the guide slightly closer to the text if the
facts are complete, and the other one much safer if they are not.

## What followed

The guide now has a section on missing facts, and points on acts
that had no effect, on terms agreed later and on payment before a decision.
The two versions are left as they were. Neither is reasonably faithful in the
sense of the guide: the faults above are open, and only one reader has looked.
No person has checked either of them.
