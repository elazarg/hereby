# What has to be in writing?

Ari promises Noa the same flat twice. A file contains the terms of the first promise. Ari also sends a message purporting to waive the right to withdraw. Was **the waiver itself** written? Even if the file contains both a written promise and the message, that question stays open.

Open the [bilingual reader](https://formal-law.github.io/hereby/#writing) or try a question.

* [Does a written statement alone meet the requirement for a document?](<https://formal-law.github.io/hereby/#writing?ask=requires(gift,second,written_document)&ask=form.present(gift,second,writing)&ask=form.met(gift,second,written_document)>)
* [Do the two statutes rely on the same document?](<https://formal-law.github.io/hereby/#writing?ask=form.met(gift,first,written_document)&ask=form.met(land,first,written_document)&ask=common_record(first)>)
* [Was the waiver in writing, and was it in the file?](<https://formal-law.github.io/hereby/#writing?ask=form.met(waiver,first,writing)&ask=form.records(waiver,packet,first)>)

The [rules](provisions.law) and [evidence](evidence.law) test the following reading of selected provisions. The transactions are hypothetical. The test for each legal consequence is separate.

| Provision | What needs a particular form | Test in this example |
| --- | --- | --- |
| [Gift Law §5(a)](https://fs.knesset.gov.il/6/law/6_lsr_210199.PDF#page=1) | Undertaking to make a future gift | A document contains a written expression of this undertaking |
| Gift Law §5(b) | Waiver of the donor's right to withdraw, if invoked | This donor expresses the waiver of withdrawal from this undertaking in writing |
| [Land Law §8](https://fs.knesset.gov.il/6/law/6_lsr_208977.PDF#page=1) | Undertaking to enter into a transaction in land | A document contains a written expression of the requisite land terms |
| Gift Law §6, document route | How an item is transferred, subject to special law | The very document delivered to the recipient entitles that recipient to this item |

Requiring a written waiver imposes no duty to waive. The example asks about the form of a waiver if someone relies on it. Neither form test requires the other test to succeed. A separate question asks whether **one document** meets both the gift and land requirements. No conclusion about title to the flat follows.

## Trace the requirement to the record

Run `lake build law` once in the repository root.

```sh
law=.lake/build/bin/law
b=examples/issues/writing/example.parts
"$law" why "$b" 'requires(gift,second,written_document)'
"$law" why "$b" 'form.present(gift,second,writing)'
"$law" why "$b" 'form.met(gift,second,written_document)'
"$law" why "$b" 'form.present(gift,first,written_document)'
"$law" why "$b" 'form.records(gift,packet,first)'
"$law" why "$b" 'form.met(waiver,first,writing)'
```

* `requires` names a provision, a transaction and a kind of form. It holds even before a document is found. The second undertaking needs a written document. The evidence establishes written words in a memo but no qualifying document for that undertaking.
* `form.present` checks for a form independently of whether the law requires it. For the first promise it names the file `packet`. Follow [`form.records`](https://formal-law.github.io/hereby/#writing?rule=form.records) to the passage `terms`. The waiver turns on `by_text`, even if the message was separate. A written statement by Bo does not count as Ari's waiver.
* `form.met` joins the two answers on all three fields. A weaker form can be present without meeting the requirement. The [library](../../../library/legal/writing.law) fixes that join and how the two forms are witnessed. The [bindings](example.parts) explicitly share the findings about written expression, document status and containment across the tests. Content and applicability depend on the provision.

## How much can a summary forget?

```sh
"$law" preserve examples/issues/writing/summary.parts form.met --from requires has_writing covers instrument
"$law" preserve "$b" common_record --from form.met
"$law" preserve "$b" common_record --from requires form.records
"$law" forget "$b" instrument handed.record
```

Both of the first two commands find differences and exit 2. The first pair agrees about which files contain writing and what each covers. Only the mode of the donor's message changes. In the second pair the file always meets the gift test and a separate annex always meets the land test. Only the finding that the file itself also states the land terms changes. Keeping the record identities resolves that question throughout this example.

The last command compares delivery of a file with delivery of a voucher for the piano. The same people and the same transfer are involved. Only the voucher entitles Noa to receive the piano. The fixture treats delivery as already credited to the donor. An inquiry into the courier would require another role.

## When is the simpler model enough?

Suppose a reviewer first asks whether a document contains writing and then whether it contains the relevant terms. For a document whose contents are all written or all unwritten, these two questions suffice to decide whether it records the terms in writing.

The [file contract](file.contract) checks that shortcut in an [independent model](open.law) of two files, two passages and two matters. It allows every combination of containment, content, writing and document status. The shortcut never misses a qualifying document. Any false positive involves a mixed file.

```sh
probe=examples/issues/writing/open.parts
"$law" verify "$probe" examples/issues/writing/file.contract
"$law" preserve "$probe" test.records --from by_file mixed
```

The second command finds a pair and exits 2. Even if the reviewer flags mixed files, moving the relevant terms from the written passage to the unwritten one leaves the summary unchanged. This comparison concerns the document test alone. A standalone written waiver still needs its own assessment.

## Assumptions and scope

Each transaction identifies one undertaking or transfer, with one donor, recipient and item. An expression is the smallest occurrence whose form and content can be judged together. One record may have several expressions. The client assesses whether an expression states the required terms, whether it is written, whether a record counts as a document and whether it confers a particular entitlement. This example tests one sufficient expression in one document. It leaves aggregation of partial writings, signatures, authenticity and the sufficiency of particular media to other rules.

An Israeli interpretation of “in writing” must account for the applicable text and date. For the older language in these enactments, consult the transition in [Interpretation Law §1](https://fs.knesset.gov.il/9/law/9_lsr_209361.PDF#page=1) and [Interpretation Ordinance §1](https://fs.knesset.gov.il/2/law/2_lsr_vn_525666.PDF#page=1). The definition of document in [Penal Law §414](https://fs.knesset.gov.il/9/law/9_lsr_311018.pdf#page=62) illustrates why document status need not imply writing in every legal context. None of these definitions is hardwired into the library.

The example stipulates complete lists except for four named disputes. Reopen one omission to see the result when membership is unknown. The [open client](open.parts) leaves all 16 input cells unsettled.

```sh
"$law" reopen "$b" 'form.met(gift,second,written_document)' 'contains(packet,memo)'
"$law" concepts "$b" examples/issues/writing/open.parts
"$law" verify examples/issues/writing/open.parts
"$law" publish "$b" he @
```

The [link to the Israeli lawbook](../israel/gift.parts) supplies the statute's transaction-level findings from the detailed model. The statute decides whether its transfer rules apply, whether the gift is complete and whether the donor has a ground for withdrawing. The [replay](../README.md#replay-the-linked-statutes) checks the linked outcomes without editing legislative history.
