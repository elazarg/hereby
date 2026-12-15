# Trial 04 · The recipient error that passes type checking

[Protocol](PROTOCOL.md) · [Draw](draw.txt) · [Reading checklist](CHECKLIST.md) · [First score](FIRST_SCORE.md) · [Try the rules](GUIDE.md)

An English rendering of a provision changed who was supposed to receive a notice. I reproduced the change in a language with explicit role checking. A local edit failed validation. Changing the vocabulary and its uses consistently passed validation and reversed both test answers.

My conclusion is to **keep the roles visible and give reviewers a way to challenge the vocabulary**. A dictionary can encode a mistake perfectly.

## A natural test of a translation

In the [enacted Hebrew Contracts (General Part) Law, §10, p. 118](https://fs.knesset.gov.il/7/law/7_lsr_208381.pdf#page=1), למציע identifies the offeror as the recipient of a withdrawal of acceptance. A [secondary English rendition, under Civil Law at §10](https://jlc.co.il/the-contract-law/) starts with the offeror but uses “offeree” for the delivery condition. I checked the printed scan. The exercise uses the Hebrew reading. The discrepancy is evidence for a test case, without speculating about anyone's intent.

Take Noa as offeree and Tal as offeror. Fix a timely event. Change only who received Noa's withdrawal. [The test program](First.lean) gets these results.

| Draft | Static check | Delivered to Tal | Delivered to Noa |
|---|---|---|---|
| Hebrew reading | Pass | Support | No support |
| Swap the recipient in use, retain the original signature | Sorts pass, pinned roles reject | No support under sorts | Support under sorts |
| Swap the recipient in both the signature and its uses | Both pass | No support | Support |

The two people share a sort. The checker can detect an inconsistency with an already accepted signature. An independently sourced example is what detects the bad signature itself. On the fictional desk example the previous [whole-question draft](desk.law) accepted an analogous replacement. It agreed with the new correct version before the edit and with the new erroneous version after it.

## Two new passages

The [draw program](draw.py) uses a [manifest](frozen.sha256) of the designs and controls. It selected one section from each of two purposefully chosen ten-section pools. I then read the passages and fixed the interpretation checklist before writing the clients. The [first-run manifest](first.sha256) records the original scores apart from the revisions. This is a single-author exercise. Hashes support replay and do not establish independent timestamps or blinding.

**Germany, full for the stated scope.** [BGB §167](https://www.gesetze-im-internet.de/bgb/__167.html) distinguishes a declaration to the intended agent from one to the relevant third party. It also addresses whether the declaration needs to use the form prescribed for the transaction. The [draft](bgb.rules) derives separate relations for conferral and the absence of that particular form requirement. The [64-record comparison](first.txt) varies declared appointment, transaction form, relevance of the counterparty and three possible deliveries. All answers match the direct recipient-set calculation. There are 20 grants and 16 form conclusions. A party relevant to another transaction cannot substitute for the correct one.

The model takes legal communication and declarative content as inputs. For paragraph 2 it can name a specific form whose use is unnecessary on this ground. Actual use of that form is outside the vocabulary. Other independent formalities, authority duration and enforceability remain open.

**Israel, partial on the frozen design.** The [notice and conduct rules](il.rules) track withdrawal delivery, the same acceptance and the same offeror. Each compares against delivery of the acceptance notice or the offeror learning of qualifying conduct. The exercise stipulates legal delivery and §6(a) status. See [§§5, 6 and 10](https://fs.knesset.gov.il/7/law/7_lsr_208381.pdf#page=1) and [§60](https://fs.knesset.gov.il/7/law/7_lsr_208381.pdf#page=7). No assertion is made about the current consolidated statute or the ultimate existence of a contract.

Both routes passed the twelve identity and missing-premise tests and all 24 timing records with zero or one observation. With no endpoint the engine supplies no affirmative conclusion. Of 48 timing records including repetitions, **12 failed** under our predeclared interpretation. We assume a later copy of the same notice cannot undo an earlier delivery. That assumption is a test of the language. It is not a researched ruling about duplicates.

| Time | Event |
|---|---|
| 2 | Tal receives the acceptance. |
| 3 | Tal receives Noa's withdrawal. |
| 4 | Tal receives a second copy of the same acceptance. |

The frozen rule asks for *some* matching delivery at or after time 3. The witness at 4 makes it succeed. Sorting the incoming file would leave that witness available. A rule about which events count must be part of the document.

### Revision after scoring

The [revised file](revised.rules) adds two lines and preserves every original clause. One of them reads

```text
In "acceptance notice delivered to" keep earliest "endpoint" per "acceptance", "offeror"
```

This first selects within each alternative and each group. Only then is the withdrawal compared to the selected observations. The grouping matters. An earlier observation for another offeror or another acceptance cannot suppress the correct event. All ties are kept. The [selection library](../../Law/Earliest.lean) proves for a list of matching times that meeting the deadline at a retained earliest time is equivalent to a nonempty list with withdrawal no later than **every** time. Adding a later copy leaves that answer invariant. This list theorem does not verify all of the parser, grouping implementation or legal reading.

The [revision checks](Revision.lean) matched 48 of 48 timing records and preserved the expected number of witnesses on 144 tie tests. Earlier events under other keys and an uncertain earlier receipt were checked separately. The two acceptance routes have separate groups. The revision leaves unresolved which legal mechanism controls when both are asserted. These are development results on known cases.

## Did stronger checks help?

[The edit generator](../../Law/Edits.lean) replaced a single argument with every other declared role in turn. It kept declarations fixed. Columns below count edits of findings and conclusions. The two checkers each require roles in the conclusion to appear in the premises.

| Client | Edits | Rejected by sorts and binding | Rejected by pinned roles and binding | Changed answers among the extra rejections |
|---|---:|---:|---:|---:|
| Fictional desk | 24 | 20 | 24 | 3 of 4 |
| German | 174 | 146 | 174 | 18 of 28 |
| Israeli | 120 | 108 | 120 | 6 of 12 |

Rejecting all such substitutions follows directly from pinning the precise name in each position. The interesting number is **24 of 40** extra rejections on the two legal files that would have changed their supported tuples. The remaining edits happened to preserve those answers. This is local sensitivity on the supplied records. It says nothing about equivalence elsewhere or how often real authors would make an error.

There are costs. The office may reasonably want to ask whether the sender also has an account. The pinned account relation only accepts the recipient role. And **six edits to German equality comparisons changed results while passing both checks**. In the Israeli example, twelve edits to time comparisons passed both checks then failed at evaluation for missing clocks. [Recorded edit results](edits.txt) show the desk, German and Israeli runs in order. A typed time coordinate and an independent check of the intended equalities would address different problems.

## Which alternatives count?

In the [German record](bgb.record) exactly one of the two potential recipients got the declaration. With two independent bits the draft produces the grant in three of four combinations. Under the stipulated evidence the grant holds in both admissible records, through different routes. Replace the relevant third party by someone connected only to another transaction. Now the grant holds in one of two records. The nearest contrary record changes both bits at once.

The [desk](desk.rules) demonstrates a stronger distinction. Ada sends a notice to either herself or Ben. Each has an account. The credited person varies. “Every admissible record supports credit for someone” holds. “Some particular person gets credit in every admissible record” fails. This difference is about the identity of a beneficiary, even when a single rule supplies every answer.

The [reviewer](../../Law/Alternatives.lean) rejects inconsistent constraints and certifies every reported contrasting pair against all admitted records. It minimizes the number of different disputed flags. Distance depends on how the evidence was encoded. Two flags for one recipient can represent a single real-world uncertainty. The pair is a witness to disagreement, without a claim of causation.

[Development checks](Control.lean) covered all 6,560 nonempty tables on three Boolean findings, with each assignment absent, supporting or unsupported. Of 6,050 tables with a disagreement, 232 required multiple changes. The direct test counted different bits using integer XOR. The legal examples and the desk have separate explicit comparison tables. The right restrictions still depend on the record and the author.

## Judgment

The experiments support reusable typed relations, explicit equality, declared alternatives and an optional first-event operation. Literal role pinning earns a place as an authoring check. I would hesitate to build it into the meaning of every relation. A person can occupy two roles, and the same fact about a person may matter in each.

The strongest next challenge is to derive constraints from a record with one recipient field and uncertain values, then compare that language with the Boolean encoding. Separately, use a source-linked list of contrasting examples to review signatures before drafting rules. The [offline exercise](explorer.py) lets a reader make predictions. No independent reader study or expert legal review has taken place.
