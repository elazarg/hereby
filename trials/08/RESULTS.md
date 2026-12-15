# Trial 08 · Which case would catch the error?

[Plan](PROTOCOL.md) · [Source rules](source.md) · [First score](FIRST_SCORE.md) · [Try the lab](GUIDE.md)

A notice arrives at time 3. A separate letter has one or more receipts. Compare two requirements on the recipient Tal.

- **Source.** Tal must get the notice no later than every letter receipt and strictly before at least one.
- **Draft.** Tal must get it strictly before every receipt.

Ten tests passed. The witnesses to the mistake were missing from the test set. Put one receipt at 3 and another at 4. The source accepts the tie because the notice also precedes the second receipt. The draft rejects it.

A fresh reviewer found this after we had already added tests for missing interpretations. I would now pair an injective text with **cases that could disprove the proposed translation**.

## Two ways to read a rule

One reviewer suggested turning [the question planner](../../Law/Questions.lean) around. In the old experiment the law was fixed, and a reviewer asked about a file. Here a set of drafts competes to describe a rule. Each question gives the reader an entire file and asks for the result. We can retain only drafts compatible with the answer.

A fresh agent wrote six [fictional source rules](source.md) and an [answer key](secret.json). One fresh reader received the prose and [printed drafts](pairs.md), with four seeded errors. Another received the prose and ten concrete cases per source, without drafts. Their [decisions](reviews.txt) and [case answers](cases.txt) were recorded separately. Both correctly distinguished all six draft pairs in the final comparison. The direct reader supplied a counterexample for each mutation. The case reader agreed with all 60 reference answers. The cases were collected in a batch and then read selectively to simulate an adaptive interview.

This was a feasibility check with model readers. The readers and author shared a model and workspace. The assignments were blinded by instructions. We have no human timing, comprehension or comparative efficacy measurement. [Scoring details](FIRST_SCORE.md).

## The danger of a perfect fit

The [first eight translations](baseline.txt) specify one recipient, strict or inclusive timing, and some or all letter receipts. Each draft is printed, read and executed by the earlier relational language with an optional earliest-event view. [Generator](../../Law/Probes.lean).

A simulated interview asks who received an otherwise timely notice, whether a tie succeeds, and whether it succeeds between two receipts. Three adaptive questions distinguish all eight drafts. Every possible sequence of three binary answers selects one. In two of the six source rules the correct interpretation was **missing**. One allowed either recipient, and the other required both. A fourth, reserved case exposed both errors. [Raw comparison](first.txt).

The size of the question menu matters as much as the number of drafts.

| Candidates | Available examples | Best adaptive worst case | Smallest fixed set |
|---|---|---:|---:|
| 8 | One recipient at a time | 3 | 5 |
| 8 | Joint delivery allowed | 3 | 3 |
| 16 including either and both | One at a time | Impossible | Impossible |
| 16 | Joint delivery allowed | 4 | 4 |

For the 16 drafts, ask about Tal alone and Noa alone with the letter at 4. These identify who is needed. Then use delivery to both for a tie and for receipts at 2 and 4. Those two cases isolate the timing question. In the single-recipient menu all four timing rules requiring both people answer no on every case. [Expanded search](Revision.lean) and [output](revision.txt).

All sixteen possible four-answer patterns again select a draft. An unmodeled condition can still pass. The opening example goes further and defeats every original case. Finding a draft and checking a draft need different guarantees.

## A certificate for reviewing one draft

Assume the intended answer depends only on the recipients and on whether the earliest and latest letter receipts fall before, at or after the notice. Also assume **monotonicity**. Adding a recipient or moving either endpoint later, holding the other conditions fixed, cannot turn success into failure. These are substantive assumptions to inspect for every new family. A requirement of an exclusive recipient, an exact count, or a maximum delay could invalidate them.

With a nonempty receipt list, six schedules represent all endpoint comparisons. For notice time 3 the schedules are [2], [2,3], [2,4], [3], [3,4] and [4]. Four possible recipient sets give 24 cases. [Lean proves](../../Law/Endpoints.lean) that the six timing patterns cover arbitrary nonempty lists of natural-number times, including repeated times. This is a theorem about the four timing tests. It does not show that a legal text depends only on them.

Now ask only about the **minimal accepted** and **maximal rejected** cases of the draft. For Tal strictly before every receipt the complete test is

| Notice recipients | Letter receipts | Draft |
|---|---|---|
| Tal only | 4 | Accept |
| Noa only | 4 | Reject |
| Both | 3 and 4 | Reject |

The third case catches the opening error. Agreement on the first forces success in every stronger situation. Agreement on the other two forces rejection in every weaker one. We check that these implications reach all 24 cases. No assumption that the intended rule is one of the 16 drafts is needed.

[The general Lean proof](../../Law/Certification.lean) gives two results. If the questions cover the universe by these implications, agreement suffices. Each boundary case is also necessary for a monotone draft against arbitrary monotone alternatives. Flip its answer alone. The resulting function is still monotone, and no other question can distinguish it. This is a minimality statement about checking a proposed answer function over an explicit universe.

[The program checks](Boundary.lean) compare all 16 printed translations with direct semantics on the 24 representative inputs. The comparison is executable testing. The general theorems concern the abstract functions. The [table](boundary.txt) also includes conjunction and disjunction of the two incomparable timing conditions. The original drafts require three or four questions. Some compound variants require five.

## What this suggests for the language

Keep the printed legal document as the recoverable artifact. Alongside it, let a library offer an explicit vocabulary of observable distinctions and a way to produce challenge cases. Record the assumptions, the verdict a reader gave and unresolved disagreements. The certificate becomes invalid if a later author admits a new observable such as receipt count. A trustworthy interface should make that dependency visible.
