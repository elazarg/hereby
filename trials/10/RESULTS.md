# Trial 10 · The same claim can have different witnesses

The fictional rule pays keeper K if K earns in every complete reading of the watch log. K earns for at least one unanswered priority flare. What if the evidence for K changes from one reading to the next?

| Reading of one damaged mark on card 6 | Priority | Unanswered | K earns |
|---|---|---|---|
| A flash on x | a and b | b | Yes |
| A flash on y | a and b | a | Yes |

**Pay.** Every reading has a witness. Requiring one common witness would withhold payment. The distinction is between ∀ reading, ∃ flare and ∃ flare, ∀ reading.

[Try the watches](GUIDE.md) · [Read the original challenge](CHECKLIST.md) · [Review the frozen score](FIRST_SCORE.md)

## How the review changed the experiment

[Claude Fable's independent review](../../reviews/09/FABLE.md) argued that the growing number of separate readers made it hard to compose the language. [Our response](../../reviews/09/RESPONSE.md) reproduces several concrete failures and describes the repairs. We chose a smaller test than replacing the evaluator. Could existing selection, time, identity and evidence mechanisms work together on one fresh case?

Before the reveal we moved earliest selection into [the common program](../../Law/Relations.lean). One [checked document](desk.framework) now carries that selection, role policy, evidence alternatives, and an absence rule. In the development example, A is an incomplete reply at minute 1, B a later complete reply at minute 2, and C a complete reply tied with A. Only the exact subset A+B exposes the effect of deleting earliest selection. C rescues the tie, B cannot rescue the first batch. [The controls](Control.lean) cover all eight subsets at three cutoffs. They also compare five ways to execute an earlier example.

We then opened the [sealed fictional provision](CHECKLIST.md). Its author received only a requested combination of features. No code or earlier experiment was provided. The [protocol](PROTOCOL.md) records the digest and predictions. We recorded the [reading](READING.md) before writing the client. The challenge is a targeted test by a fresh agent. An externally timestamped commitment, an independently sampled corpus and evaluation by human readers remain outstanding.

## What transferred

| Measure | Frozen language | Revision |
|---|---:|---:|
| Priority labels, including ties | 15/15 | 15/15 |
| Unanswered priority labels | 15/15 | 15/15 |
| K’s stipend eligibility on each reading | 15/15 | 15/15 |
| Decision across the readings of a card | 0/9 directly expressible | 9/9 |

All four deliberately damaged translations were distinguished by at least one case. [The first output](first.txt) records which named columns changed. An independent [Python implementation](explorer.py) takes minima by quay, checks each flash in the next two minutes, and compares all four results with the revised evaluator. It also checks the decision for every subset of readings, including an empty family.

The hard part was card 8. The damaged mark is **either** an earlier rival flare **or** an answering flash. In one reading K loses priority. In the other K gets an answer. Both defeat the stipend. Discarding the mark or separating the alternatives into independent optional facts creates a spurious third possibility in which K wins.

The selection operator we expected to use could not directly group alternatives that moved between quays or even between types of event. The first client instead introduced a single domain of possible entries. Each damaged mark selects one entire entry. The [same program](quay.rules) on every card looks for two kinds of defeater, an earlier rival and a matching answer. It uses two questions per candidate and a [fixed clock table](clock.txt) with eight limits. This is a real transfer of the more general absence operation. It gives weaker support for the ergonomics of the earliest syntax than a score of 15/15 might suggest. The [first score](FIRST_SCORE.md) lists the other workarounds, including an unused timestamped value for a blank watch.

## What changed after scoring

```text
Across readings under "Roll"
  test "stipend" for "K"
  if all "Pay"
  if some but not all "Hold"
  if none "Refuse"
```

[The framework](../../Law/Framework.lean) tests a particular result tuple in each complete record. A clause may have two witnesses and still support the same tuple once. The three labels are authored choices. The test requires a nonempty family and complete downstream evaluations. Missing coverage yields an unresolved decision. It does not count as a negative result or a discretionary hold.

Lean proves that the unanimous branch is reached exactly when there is at least one reading, every result list is available, and each has a derivation of the tested tuple. Another checked inverse covers the program, evidence, window and decision text. These claims concern the stated interpreter. They say nothing about whether a real reader would notice an incorrectly chosen scope.

The challenge author independently agreed with the first score and pointed out that the inclusive comparison edit lets a flare defeat itself. [A follow-up case](Extra.lean) isolates distinct flares. Two simultaneous K flares at 7 on the same channel are either both answered by a flash at 9 or both unanswered by a flash at 7. The latter supplies two grounds for one stipend. The final decision is Hold. The edited rule that lets distinct ties defeat each other gives Refuse. [The check](extra.txt) confirms the difference. This is an additional test on known mechanics.

## What I would keep

Keep the order of quantification visible. Every office that resolves alternative readings should identify the exact proposition tested across them. The evidence suggests that record-level uncertainty, missing coverage and a substantive direction to hold for inquiry are separate concepts.

Next, eliminate duplicated event attributes in the watch example. A useful test would let the same choice of an entry bind its timestamp, kind, quay and channel just once, and require every downstream view to use that identity. Compare the rule length and surviving wrong translations with this version before adopting a more general chaining language.
